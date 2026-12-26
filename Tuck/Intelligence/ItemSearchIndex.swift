import Accelerate
import Foundation
import NaturalLanguage

/// Keep the snapshot, inverted index and local embedding together, off the main actor.
actor ItemSearchIndex {
    nonisolated struct Candidate: Sendable {
        let row: Int
        let hit: SearchHit
        let confident: Bool
    }

    private nonisolated enum Field: Int {
        case title = 100, alias = 82, tag = 68, location = 54, details = 38, text = 24
    }

    private nonisolated struct Posting {
        let row: Int
        let field: Field
        let reason: String?
    }

    private nonisolated struct Match {
        var score: Double
        var reason: String?
        var confident: Bool
    }

    private var library = [ItemSnapshot]()
    private var titles = [[String]]()
    private var postings = [String: [Posting]]()
    private var vocabulary = [String]()
    private var deletions = [String: [String]]()
    private lazy var embedding = NLEmbedding.wordEmbedding(for: .english)
    private lazy var dates = RelativeDateTimeFormatter()
    private var vectors = [String: [Double]]()

    func candidates(for query: ItemQuery, in items: [ItemSnapshot]) -> [Candidate] {
        guard !Task.isCancelled, !query.words.isEmpty || query.expiry != nil else { return [] }
        // Comparing snapshots also catches unsaved edits and place renames that don't touch updatedAt.
        if items != library { rebuild(items) }
        guard !Task.isCancelled else { return [] }

        var matches = matchingRows(query)
        // A literal in an unrelated row might have prevented correction of a typo.
        if matches.isEmpty, query.words.count > 1, !Task.isCancelled {
            matches = matchingRows(query, includeCorrections: true)
        }
        guard !Task.isCancelled, query.words.isEmpty || !matches.isEmpty else { return [] }

        var ranked = [Candidate]()
        var descriptions = [Date: String]()
        for (row, item) in items.enumerated() where query.includes(item.expiryDate) {
            var match: Match
            if query.words.isEmpty {
                match = Match(score: 1, confident: true)
            } else if let found = matches[row] {
                match = found
                match.score /= Double(query.words.count)
                if !query.placeOnly, titles[row] == query.words { match.score += 20 }
            } else {
                continue
            }
            if query.expiry != nil, let date = item.expiryDate {
                let day = Calendar.current.startOfDay(for: date)
                if descriptions[day] == nil { descriptions[day] = query.expiryDescription(date, using: dates) }
                match.reason = descriptions[day]
            }
            let hit = SearchHit(id: item.id, score: match.score, reason: match.reason)
            ranked.append(Candidate(row: row, hit: hit, confident: match.confident))
        }
        ranked.sort { a, b in
            if a.hit.score != b.hit.score { return a.hit.score > b.hit.score }
            if query.expiry != nil, let lhs = items[a.row].expiryDate, let rhs = items[b.row].expiryDate, lhs != rhs {
                return query.expiry == .overdue ? lhs > rhs : lhs < rhs
            }
            return a.row < b.row
        }
        return ranked
    }

    private func matchingRows(_ query: ItemQuery, includeCorrections: Bool = false) -> [Int: Match] {
        var matches = [Int: Match]()
        for (position, word) in query.words.enumerated() {
            let next = matchesForWord(word, placeOnly: query.placeOnly, includeCorrections: includeCorrections)
            if position == 0 {
                matches = next
            } else {
                // Every requested word must be explained, possibly across different fields.
                for (row, earlier) in matches {
                    if let later = next[row] {
                        matches[row] = Match(score: earlier.score + later.score, reason: earlier.reason ?? later.reason,
                                             confident: earlier.confident && later.confident)
                    } else {
                        matches[row] = nil
                    }
                }
            }
            if matches.isEmpty || Task.isCancelled { return [:] }
        }
        return matches
    }

    private func rebuild(_ items: [ItemSnapshot]) {
        titles.removeAll(keepingCapacity: true)
        postings.removeAll(keepingCapacity: true)
        deletions.removeAll(keepingCapacity: true)
        library = []
        var names = Set<String>()
        for (row, item) in items.enumerated() {
            if Task.isCancelled { return }
            let title = ItemQuery.tokens(item.title)
            titles.append(title)
            names.formUnion(title)
            add(title, row, .title)
            for alias in item.aliases {
                let words = ItemQuery.tokens(alias)
                names.formUnion(words)
                add(words, row, .alias, "Also: \(alias)")
            }
            for tag in item.tags { add(ItemQuery.tokens(tag), row, .tag, "Tag: \(tag)") }
            if item.kind.isPaper {
                add([item.kind.rawValue], row, .tag, item.kind.label)
            }
            for place in [item.placeName, item.spot].compactMap({ $0 }) where !place.isEmpty {
                add(ItemQuery.tokens(place), row, .location, place)
            }
            if let merchant = item.merchant {
                add(ItemQuery.tokens(merchant), row, .details, merchant)
            }
            if let amount = item.amount {
                add(ItemQuery.tokens(amount), row, .details, amount)
            }
            add(ItemQuery.tokens(item.details), row, .details, String(item.details.prefix(64)))
            add(ItemQuery.tokens(item.recognizedText), row, .text)
        }
        vocabulary = postings.keys.sorted()
        // One-deletion keys bound fuzzy work to plausible neighbors, even with long OCR.
        for word in vocabulary where Self.canCorrect(word) {
            if Task.isCancelled { return }
            for key in Self.deletingOneLetter(word) {
                deletions[key, default: []].append(word)
            }
        }
        // Items share vectors for matching title/alias tokens. Reuse them across library edits.
        vectors = vectors.filter { names.contains($0.key) }
        for word in names where vectors[word] == nil && word.count >= 3 && word.allSatisfy(\.isLetter) {
            if Task.isCancelled { return }
            vectors[word] = vector(for: word)
        }
        library = items
    }

    private func add(_ words: [String], _ row: Int, _ field: Field, _ reason: String? = nil) {
        for word in Set(words) {
            let why = field == .text ? "Text in photo: \(word)" : reason
            postings[word, default: []].append(Posting(row: row, field: field, reason: why))
        }
    }

    private func matchesForWord(_ word: String, placeOnly: Bool, includeCorrections: Bool) -> [Int: Match] {
        var result = [Int: Match]()
        let length = word.count
        func consider(_ token: String, _ quality: Double, related: Bool = false) {
            guard let entries = postings[token] else { return }
            let reliable = !related && (quality == 1 || (quality >= 0.9 && length >= 3) || length >= 5)
            for entry in entries {
                if placeOnly && entry.field != .location { continue }
                if related && entry.field != .title && entry.field != .alias { continue }
                let score = Double(entry.field.rawValue) * quality
                if score > (result[entry.row]?.score ?? 0) {
                    let reason = related ? "Related to \(token)" : entry.reason
                    result[entry.row] = Match(score: score, reason: reason, confident: reliable && entry.field != .text)
                }
            }
        }

        // Binary search for the first possible prefix, then walk just that range.
        var low = 0, high = vocabulary.count
        while low < high {
            let mid = (low + high) / 2
            if vocabulary[mid] < word { low = mid + 1 } else { high = mid }
        }
        while low < vocabulary.count, vocabulary[low].hasPrefix(word) {
            consider(vocabulary[low], vocabulary[low] == word ? 1 : 0.9)
            low += 1
        }
        if word.count >= 4, word.hasSuffix("s") { consider(String(word.dropLast()), 0.95) }

        if (includeCorrections || result.isEmpty), Self.canCorrect(word) {
            for candidate in deletions[word] ?? [] { consider(candidate, 0.75) }
            for short in Self.deletingOneLetter(word) {
                consider(short, 0.75)
                for candidate in deletions[short] ?? [] where Self.isSubstitutionOrSwap(word, candidate) {
                    consider(candidate, 0.75)
                }
            }
        }
        // Only expand an unexplained term. Never add distant neighbors to a literal match.
        if result.isEmpty, !placeOnly, word.count >= 3, let query = vector(for: word) {
            for (name, vector) in vectors {
                let cosine = vDSP.dot(query, vector)
                if cosine >= 0.78 { consider(name, 0.5 * cosine, related: true) }
            }
        }
        return result
    }

    private func vector(for word: String) -> [Double]? {
        guard let values = embedding?.vector(for: word) else { return nil }
        let norm = vDSP.sumOfSquares(values).squareRoot()
        return norm > 0 ? vDSP.divide(values, norm) : nil
    }

    private static func canCorrect(_ word: String) -> Bool {
        (4...24).contains(word.count) && word.allSatisfy(\.isLetter)
    }

    private static func deletingOneLetter(_ word: String) -> Set<String> {
        Set(word.indices.map { index in
            var shorter = word
            shorter.remove(at: index)
            return shorter
        })
    }

    private static func isSubstitutionOrSwap(_ lhs: String, _ rhs: String) -> Bool {
        // Same-length words sharing a deletion can also be a move by several places.
        let a = Array(lhs), b = Array(rhs)
        guard a.count == b.count else { return false }
        let differences = a.indices.filter { a[$0] != b[$0] }
        if differences.count == 1 { return true }
        guard differences.count == 2 else { return false }
        let i = differences[0], j = differences[1]
        return j == i + 1 && a[i] == b[j] && a[j] == b[i]
    }
}
