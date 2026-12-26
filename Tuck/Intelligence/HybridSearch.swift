import Foundation

nonisolated struct HybridSearch: ItemSearching {
    private let index = ItemSearchIndex()

    func hits(for query: String, in items: [ItemSnapshot]) async -> [SearchHit] {
        await index.candidates(for: ItemQuery(query), in: items).map(\.hit)
    }

    func answer(for query: String, from items: [ItemSnapshot]) async -> SearchAnswer? {
        let question = ItemQuery(query)
        let hits = await index.candidates(for: question, in: items)
        guard !Task.isCancelled, let best = hits.first, best.confident else { return nil }
        // Ordering breaks ties for browsing. It is not evidence for an answer.
        if hits.count > 1, question.placeOnly || question.words.isEmpty || hits[1].hit.score >= best.hit.score * 0.85 {
            return nil
        }
        let item = items[best.row]
        if question.expiry != nil, let date = item.expiryDate {
            return SearchAnswer(itemID: item.id, headline: item.title, detail: question.expiryDescription(date) + ".")
        }
        let location = [item.placeName, item.spot].compactMap { $0?.trimmed }
            .filter { !$0.isEmpty }.joined(separator: ", ")
        guard !location.isEmpty else { return nil }
        return SearchAnswer(itemID: item.id, headline: location,
                            detail: "You saved “\(item.title)” \(question.relativeDay(item.createdAt)).")
    }
}

nonisolated struct ItemQuery {
    enum Expiry { case soon, overdue, any }
    let words: [String]
    let placeOnly: Bool
    let expiry: Expiry?
    private let calendar = Calendar.current
    private let today: Date
    private let end: Date

    init(_ query: String) {
        today = calendar.startOfDay(for: .now)
        end = calendar.date(byAdding: .day, value: 31, to: today) ?? today
        var terms = Self.tokens(query)[...]
        // Strip question framing only at the front. "Lost and found" remains searchable.
        let filler: Set<String> = ["where", "wheres", "what", "whats", "which", "when", "did", "do",
                                   "does", "i", "have", "is", "are", "was", "my", "the", "put", "leave",
                                   "stored", "keep", "kept", "find", "show", "me"]
        terms = terms.drop(while: { filler.contains($0) })
        placeOnly = terms.first == "in" || terms.first == "inside"
        if placeOnly { terms = terms.dropFirst().drop(while: { $0 == "my" || $0 == "the" }) }

        let dates: Set<String> = ["expire", "expires", "expiring", "expiry", "expiration", "due"]
        if terms.contains("overdue") || terms.contains("expired") {
            expiry = .overdue
        } else if !dates.isDisjoint(with: terms) {
            expiry = terms.contains("soon") || terms.contains("expiring") ? .soon : .any
        } else {
            expiry = nil
        }
        if expiry != nil {
            let ignored = dates.union(["soon", "expired", "overdue", "date", "of", "my", "the", "is", "are",
                                       "items", "things", "for"])
            words = terms.filter { !ignored.contains($0) }
        } else {
            words = Array(terms)
        }
    }

    static func tokens(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "’", with: "").replacingOccurrences(of: "'", with: "")
            .split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    func includes(_ date: Date?) -> Bool {
        guard let expiry else { return true }
        guard let date else { return false }
        switch expiry {
        case .soon: return today <= date && date < end
        case .overdue: return date < today
        case .any: return true
        }
    }

    func expiryDescription(_ date: Date, using formatter: RelativeDateTimeFormatter = .init()) -> String {
        let verb = date < today ? "Expired" : "Expires"
        return "\(verb) \(relativeDay(date, using: formatter))"
    }

    func relativeDay(_ date: Date, using formatter: RelativeDateTimeFormatter = .init()) -> String {
        let day = calendar.startOfDay(for: date)
        if day == today { return "today" }
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: day, relativeTo: today)
    }
}
