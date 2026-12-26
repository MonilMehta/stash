import Foundation
import Testing
@testable import Tuck

@Suite(.serialized)
nonisolated struct HybridSearchTests {
    private let search = HybridSearch()

    private func item(_ title: String, alias: String? = nil, tag: String? = nil,
                      place: String? = nil, spot: String = "", details: String = "",
                      text: String = "", expiry: Date? = nil, saved: Date = .now) -> ItemSnapshot {
        ItemSnapshot(id: UUID(), title: title, details: details, kind: expiry == nil ? .object : .document,
                     tags: tag.map { [$0] } ?? [], aliases: alias.map { [$0] } ?? [],
                     recognizedText: text, placeName: place, spot: spot, merchant: nil, amount: nil,
                     purchaseDate: nil, expiryDate: expiry, createdAt: saved, updatedAt: .now, isFavorite: false)
    }

    @Test func fieldsRankInOrderAndOnlyIndirectHitsExplainWhy() async {
        let ranked = [
            item("Amber necklace", tag: "amber"), item("Pendant", alias: "amber"),
            item("Bracelet", tag: "amber"), item("Earrings", spot: "Amber box"),
            item("Ring", details: "Set with amber"), item("Receipt", text: "AMBER £35")
        ]
        let hits = await search.hits(for: "amber", in: Array(ranked.reversed()))
        #expect(hits.map(\.id) == ranked.map(\.id))
        #expect(hits.first?.reason == nil)
        #expect(hits.dropFirst().allSatisfy { $0.reason?.isEmpty == false })
    }

    @Test func handlesQuestionsFoldingPrefixesAndSmallTypos() async {
        let grinder = item("Café grinder")
        let library = [item("Passport"), item("Café mug"), grinder]
        for query in ["Where are my CAFE grin?", "Where did I put my grinder?", "grnider", "grider"] {
            let hits = await search.hits(for: query, in: library)
            #expect(hits.first?.id == grinder.id, "Query \(query)")
        }
    }

    @Test func suppressesEmptyQueriesAndWeakMatches() async {
        let keys = item("Car keys")
        let library = [keys, item("Passport", alias: "Travel document")]
        let hits = await search.hits(for: "keys", in: library)
        #expect(hits.map(\.id) == [keys.id])
        for query in ["  ", "where are my", "xylophone"] {
            let matches = await search.hits(for: query, in: library)
            #expect(matches.isEmpty)
            #expect(await search.answer(for: query, from: library) == nil)
        }
    }

    @Test func placeQuestionUsesCurrentLocationEvenAfterAnEdit() async {
        var drill = item("Drill", place: "Garage")
        let opener = item("Garage opener", place: "Hallway", text: "Garage")
        let query = "What’s in the garage?"
        let before = await search.hits(for: query, in: [opener, drill])
        #expect(before.map(\.id) == [drill.id])
        drill.placeName = "Desk"
        let after = await search.hits(for: query, in: [opener, drill])
        #expect(after.isEmpty)
    }

    @Test func keepsLocationQualifiersAndResolvesTyposAcrossFields() async {
        let car = item("Car keys", spot: "Left drawer")
        let library = [car, item("Manual", spot: "Right drawer", text: "KYES")]
        for query in ["left drawer", "car kyes", "keys drawer"] {
            let hits = await search.hits(for: query, in: library)
            #expect(hits.map(\.id) == [car.id])
        }
    }

    @Test func weakSuggestionsDoNotBecomeAnswers() async {
        let library = [item("Case", alias: "pouch", place: "Desk")]
        #expect(await search.answer(for: "Where is my cash?", from: library) == nil)
        #expect(await search.answer(for: "c", from: library) == nil)
        #expect(await search.answer(for: "pouch", from: library)?.headline == "Desk")
    }

    @Test func expiringSoonIncludesTodayThroughDayThirtyInDateOrder() async throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        func day(_ offset: Int) throws -> Date {
            try #require(calendar.date(byAdding: .day, value: offset, to: today))
        }
        let first = item("Bill", expiry: today)
        let last = item("Warranty", expiry: try day(31).addingTimeInterval(-1))
        let passport = item("Passport", expiry: try day(1))
        let library = [last, item("License", expiry: try day(31)), passport, item("Card"),
                       item("Policy", expiry: try day(-1)), first]
        let hits = await search.hits(for: "expiring soon", in: library)
        #expect(hits.map(\.id) == [first.id, passport.id, last.id])
        let answer = try #require(await search.answer(for: "expiring soon", from: [passport]))
        #expect(answer.itemID == passport.id)
        #expect(answer.detail.localizedCaseInsensitiveContains("tomorrow"))
    }

    @Test func answersUseOnlyTheWinnersFieldsAndWithholdTies() async throws {
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: .now))
        let car = item("Car keys", place: "Hallway", spot: "top drawer", saved: yesterday)
        let library = [item("House keys", place: "Desk"), car]
        #expect(await search.answer(for: "Where are my keys?", from: library) == nil)
        let answer = try #require(await search.answer(for: "Where are my car keys?", from: library))
        #expect(answer.itemID == car.id)
        #expect(answer.headline == "Hallway, top drawer")
        #expect(answer.detail.localizedCaseInsensitiveContains(car.title))
        #expect(answer.detail.localizedCaseInsensitiveContains("yesterday"))
    }

    @Test func warmSearchTimeForThousandItems() async {
        let names = ["Laptop charger", "Desk lamp", "Car keys", "Coffee maker", "Cordless drill"]
        let library = (0..<1_000).map { i in
            item("\(names[i % names.count]) \(i)", alias: "Model \(i)", tag: "equipment",
                 place: i.isMultiple(of: 3) ? "Garage" : "Office", spot: "Shelf \(i % 12)",
                 details: "Black casing with silver trim", text: "Serial No. AX\(10_000 + i)\nMade in Japan")
        }
        let queries = ["cha", "where are my car keys", "dril", "grinder", "chager", "AX10421"]
        let warmup = await search.hits(for: "lamp", in: library)
        #expect(warmup.count == 200)
        let clock = ContinuousClock()
        let start = clock.now
        for _ in 0..<5 {
            for query in queries {
                _ = await search.hits(for: query, in: library)
            }
        }
        let mean = (clock.now - start) / (5 * queries.count)
        print("HybridSearch, 1,000 items, warm mean \(mean / Duration.milliseconds(1)) ms")
    }
}
