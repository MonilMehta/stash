import CoreGraphics
import Foundation
import Testing
@testable import Tuck

private nonisolated struct ControlledAnalyzer: PhotoAnalyzing {
    let events: AsyncThrowingStream<AnalysisEvent, any Error>

    func analyze(_ image: CGImage, knownPlaces: [String]) -> AsyncThrowingStream<AnalysisEvent, any Error> {
        events
    }
}

@MainActor struct CaptureModelTests {
    private func waitUntil(_ ready: () -> Bool) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(5))
        while !ready() {
            try #require(clock.now < deadline)
            try await Task.sleep(for: .milliseconds(1))
        }
    }

    @Test func waitsForANameAndKeepsEditsDuringRefinement() async throws {
        let (events, output) = AsyncThrowingStream<AnalysisEvent, any Error>.makeStream()
        let model = CaptureModel()
        model.load(from: .library, analyzer: ControlledAnalyzer(events: events), places: []) { .pixel }
        defer { model.cancel() }
        output.yield(.sticker(.pixel, frame: CGRect(x: 0, y: 0, width: 1, height: 1)))
        try await waitUntil { model.cutout != nil }
        await model.makePrint(reduceMotion: true)
        model.reveal()
        #expect(model.phase == .scanning)
        #expect(!model.canSave)

        var draft = CaptureAnalysis.empty
        draft.title = "Keys"
        output.yield(.draft(draft))
        try await waitUntil { model.readyToReveal }
        model.reveal()
        #expect(model.reading)
        #expect(model.canSave)
        model.title = "  "
        #expect(!model.canSave)
        model.title = "Spare keys"
        model.place = "Desk"
        model.expiry = nil

        draft.title = "Car keys"
        draft.suggestedPlace = "Hallway"
        draft.suggestedSpot = "Top drawer"
        draft.document = DocumentFacts(expiryDate: .now)
        output.yield(.finished(draft))
        output.finish()
        try await waitUntil { !model.reading }
        #expect(model.analysisForSave.title == "Spare keys")
        #expect(model.analysisForSave.document?.expiryDate == nil)
        #expect(model.place == "Desk")
        #expect(model.spot.isEmpty)
        model.place = "hallway"
        #expect(model.spot == "Top drawer")
        model.spot = ""
        #expect(model.spot.isEmpty)
    }

    #if DEBUG && targetEnvironment(simulator)
    @Test(arguments: ["sample-keys", "sample-passport", "sample-receipt"])
    func samplesCarryTheRightNameAndPaperFactsBeforeSave(_ file: String) async throws {
        let sample = try #require(SampleLibrary.samples.first { $0.file == file })
        let original = try #require(SampleLibrary.image(file))
        let image = try await CaptureInput.image(sample: original)
        let source = ControlledAnalyzer(events: AsyncThrowingStream { output in
            output.yield(.textRegions([]))
            output.yield(.draft(.empty))
            output.yield(.finished(.empty))
            output.finish()
        })
        var hasSticker = false
        var draft: CaptureAnalysis?
        var result: CaptureAnalysis?
        for try await event in SimulatorAnalyzer(analyzer: source).analyze(image, knownPlaces: []) {
            switch event {
            case .textRegions: break
            case .sticker: hasSticker = true
            case .draft(let value):
                #expect(hasSticker == !sample.kind.isPaper)
                draft = value
            case .finished(let value): result = value
            }
        }
        let first = try #require(draft)
        #expect(first == result)
        #expect(first.title == sample.title)
        #expect(first.kind == sample.kind)
        #expect(first.suggestedPlace == nil)
        if sample.kind == .warranty {
            let calendar = Calendar(identifier: .gregorian)
            #expect(first.document?.amount == "$249.00")
            #expect(first.document?.expiryDate == calendar.date(from: DateComponents(year: 2027, month: 12, day: 12)))
        } else {
            #expect(first.document?.expiryDate == nil)
        }
    }
    #endif
}
