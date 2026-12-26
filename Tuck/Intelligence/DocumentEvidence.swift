import Foundation

/// Evidence comes exclusively from OCR. A model can disambiguate a printed value,
/// but it can't supply a missing currency, change a total, or swap labeled dates.
nonisolated struct DocumentEvidence: Sendable {
    let kind: ItemKind?
    let facts: DocumentFacts

    private let locale: Locale
    private let headings: [String]
    private let unmarkedDates: Set<Date>
    private let printedExpiry: Date?

    init(text: String, locale: Locale = .current) {
        self.locale = locale
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmed }.filter { !$0.isEmpty }
        let lower = text.lowercased()
        let warranty = lower.contains(/\b(?:warranty|guarantee)\b/)
        let sale = lower.contains(/\b(?:receipt|invoice|bill)\b/)
        let document = lower.contains(/\b(?:passport|certificate|licen[cs]e|date of birth|statement|policy)\b/)
        let parser = PrintedDateParser(locale: locale)
        var purchase: Date?
        var expiry: Date?
        var unmarked = [Date]()
        var merchant: String?
        var bestAmount: (value: String, rank: Int)?
        var previous = ""

        for line in lines {
            let lowerLine = line.lowercased()
            var start = lowerLine.startIndex
            for match in lowerLine.matches(of: PrintedDateParser.pattern) {
                let prefix = String(lowerLine[start..<match.range.lowerBound]).trimmed
                let label = prefix.isEmpty ? previous : prefix
                start = match.range.upperBound
                guard let date = parser.parse(String(match.output)) else { continue }
                if label.contains(/\b(?:expiry|expiration|expires?|exp|valid (?:until|till|through|thru|to)|due|pay by|use by|best before|ends?)\b/) {
                    expiry = expiry ?? date
                } else if label.contains(/\b(?:purchase[d]?|bought|sold|ordered|invoice|bill|paid|transaction|sale)\b/) {
                    purchase = purchase ?? date
                } else if !label.contains(/\b(?:birth|dob|issue[d]?|printed|manufactur(?:e[d]?|ing)|mfg|valid from)\b/) {
                    unmarked.append(date)
                }
            }

            if let label = line.firstMatch(of: /^(?:merchant|seller|vendor|sold by|billed by|store)(?: name)?\s*[:\-]\s*/.ignoresCase()) {
                let name = String(line[label.range.upperBound...]).trimmed
                if Self.isHeading(name) { merchant = name }
            }
            // Never mistake part of a printed date for a currency-free total.
            let withoutDates = line.replacing(PrintedDateParser.pattern, with: " ")
            if let candidate = Self.amount(in: withoutDates, previous: previous),
               candidate.rank >= (bestAmount?.rank ?? 0) {
                bestAmount = candidate
            }
            previous = lowerLine
        }

        let receipt = sale || (bestAmount?.rank ?? 0) >= 2 || lower.contains(/\b(?:sold by|payment received|purchase date)\b/)
        if warranty {
            kind = .warranty
        } else if receipt {
            kind = .receipt
        } else if document || expiry != nil {
            kind = .document
        } else {
            kind = nil
        }

        headings = receipt || warranty ? lines.prefix(4).filter(Self.isHeading) : []
        // The first line can be a product name. Only promote a business heading
        // automatically. The model can identify an unlabelled seller from OCR.
        if sale, let first = lines.first, headings.first == first,
           first.lowercased().contains(/\b(?:ltd|llc|inc|corp|store|market|mart|retail|shop|supermarket)\b/) {
            merchant = merchant ?? first
        }
        if (receipt || warranty), unmarked.count == 1 {
            purchase = purchase ?? unmarked.first
        }
        unmarkedDates = Set(unmarked)
        printedExpiry = expiry
        if expiry == nil, warranty, let purchase, let months = Self.warrantyMonths(in: lower) {
            expiry = parser.calendar.date(byAdding: .month, value: months, to: purchase)
        }
        facts = DocumentFacts(merchant: merchant, amount: bestAmount?.value, purchaseDate: purchase, expiryDate: expiry)
    }

    func verified(merchant: String?, amount: String?, purchaseDate: String?, expiryDate: String?) -> DocumentFacts {
        let parser = PrintedDateParser(locale: locale)
        var result = DocumentFacts()
        if let proposed = merchant?.trimmed.lowercased(), !proposed.isEmpty {
            let candidates = facts.merchant.map { [$0] } ?? headings
            result.merchant = candidates.first { $0.lowercased() == proposed }
        }
        if let amount, let printed = facts.amount,
           amount.lowercased().filter({ !$0.isWhitespace }) == printed.lowercased().filter({ !$0.isWhitespace }) {
            result.amount = printed
        }
        if let purchaseDate, let date = parser.parse(purchaseDate),
           facts.purchaseDate.map({ date == $0 }) ?? unmarkedDates.contains(date) {
            result.purchaseDate = date
        }
        if let expiryDate, let date = parser.parse(expiryDate), date != result.purchaseDate,
           printedExpiry.map({ date == $0 }) ?? (unmarkedDates.contains(date) && date != facts.purchaseDate) {
            result.expiryDate = date
        }
        return result
    }

    private static func isHeading(_ name: String) -> Bool {
        guard (2...64).contains(name.count), name.filter(\.isLetter).count >= 2,
              !name.contains(/[:@\/\p{Sc}]|\d{3}/) else { return false }
        return !name.lowercased().contains(/\b(?:receipt|invoice|bill|total|date|amount|warranty|guarantee|customer|buyer|sold to|thank you|welcome|order|passport|tax|payment|www)\b/)
    }

    private static func amount(in line: String, previous: String) -> (value: String, rank: Int)? {
        let money = #/(?:(?:\p{Sc}|\b(?:INR|USD|EUR|GBP|CAD|AUD|JPY|Rs\.?))\s*)?\d+(?:[.,]\d+|[ \u{00A0}\u{202F}]\d{3})*(?:\s*(?:\p{Sc}|(?:INR|USD|EUR|GBP|CAD|AUD|JPY)\b))?/#.ignoresCase()
        var best: (value: String, rank: Int)?
        for match in line.matches(of: money) {
            let prefix = String(line[..<match.range.lowerBound]).trimmed.lowercased()
            let label = prefix.isEmpty ? previous : prefix
            let value = String(match.output).trimmed
            let rank: Int
            if label.contains(/\b(?:sub\s*total|tax|vat|gst|discount|change|tendered|savings)\s*[:=\-]?\s*$/) {
                continue
            } else if label.contains(/\b(?:(?:grand|net|invoice|bill) total|amount (?:due|payable)|balance due)\s*[:=\-]?\s*$/) {
                rank = 3
            } else if label.contains(/\b(?:total(?: amount| due| paid| payable)?|paid|amount)\s*[:=\-]?\s*$/) {
                rank = 2
            } else if value.contains(where: \.isLetter) || value.contains(/\p{Sc}/) {
                rank = 1
            } else {
                continue
            }
            if rank >= (best?.rank ?? 0) { best = (value, rank) }
        }
        return best
    }

    private static func warrantyMonths(in text: String) -> Int? {
        let duration = /\b(\d{1,3}|one|two|three)[\s\-]*(years?|yrs?|months?|mos?)\b/
        for match in text.matches(of: duration) {
            let before = text[..<match.range.lowerBound]
            let after = text[match.range.upperBound...]
            guard before.contains(/\b(?:warranty|guarantee)(?: period| valid)?(?: for| of)?\s*[:\-]?\s*$/)
                    || after.contains(/^\s*(?:limited\s+)?(?:warranty|guarantee)\b/) else { continue }
            let words = ["one": 1, "two": 2, "three": 3]
            guard let count = Int(match.1) ?? words[String(match.1)] else { continue }
            let months = match.2.hasPrefix("y") ? count * 12 : count
            if (1...600).contains(months) { return months }
        }
        return nil
    }
}

/// Require a complete date. Inferring a year from today's date can create a false reminder.
private nonisolated struct PrintedDateParser {
    static var pattern: Regex<Substring> {
        #/\b(?:\d{4}[-.\/]\d{1,2}[-.\/]\d{1,2}|\d{1,2}[-.\/]\d{1,2}[-.\/](?:\d{4}|\d{2})|(?:\d{1,2}[\s.\-]+\p{L}{3,}|\p{L}{3,}[\s.\-]+\d{1,2})[.,\s\-]+\d{4})\b/#
    }
    let calendar: Calendar
    private let monthFirst: Bool

    init(locale: Locale) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        self.calendar = calendar
        let format = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: locale) ?? "d/M/y"
        monthFirst = format.first { $0 == "M" || $0 == "d" } == "M"
    }

    func parse(_ text: String) -> Date? {
        let value = text.trimmed.lowercased()
        guard value.wholeMatch(of: Self.pattern) != nil else { return nil }
        let parts = value.split { !$0.isNumber && !$0.isLetter }
        guard parts.count == 3 else { return nil }
        let yearFirst = parts[0].count == 4 && parts[0].first?.isNumber == true
        let rawYear = parts[yearFirst ? 0 : 2]
        guard var year = Int(rawYear) else { return nil }
        if rawYear.count == 2 { year += year < 70 ? 2000 : 1900 }
        let first = parts[yearFirst ? 2 : 0]
        let second = parts[1]
        let day: Int
        let month: Int
        if let a = Int(first), let b = Int(second) {
            let isMDY = !yearFirst && (b > 12 || (a <= 12 && monthFirst))
            (day, month) = isMDY ? (b, a) : (a, b)
        } else {
            let name = String(Int(first) == nil ? first : second)
            let names = calendar.monthSymbols + calendar.shortMonthSymbols + Calendar(identifier: .gregorian).monthSymbols
            guard let n = Int(first) ?? Int(second),
                  let index = names.firstIndex(where: {
                      let symbol = $0.lowercased().trimmingCharacters(in: .punctuationCharacters)
                      return symbol == name || (name.count >= 3 && symbol.hasPrefix(name))
                  }) else { return nil }
            (day, month) = (n, index % 12 + 1)
        }
        let components = DateComponents(year: year, month: month, day: day)
        guard components.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: components)
    }
}
