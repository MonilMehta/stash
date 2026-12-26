import CoreGraphics
import Foundation
import FoundationModels
import Testing
@testable import Tuck

nonisolated struct OnDeviceAnalyzerTests {
    private func naming(text: String, labels: [String] = [], barcodes: [String] = []) -> CaptureNaming {
        let evidence = DocumentEvidence(text: text)
        let photo = PhotoVision(text: text, labels: labels, barcodes: barcodes,
                                isDocument: evidence.kind != nil, evidence: evidence)
        return CaptureNaming(photo: photo, knownPlaces: ["Hallway"])
    }

    private func stream(_ json: String...) throws -> AsyncThrowingStream<GeneratedContent, any Error> {
        let inputs = try json.map { try GeneratedContent(json: $0) }
        return AsyncThrowingStream { output in
            for input in inputs { output.yield(input) }
            output.finish()
        }
    }

    @Test func noModelPrefersSubjectOverFurnitureAndKeepsBarcodeSearchable() {
        let keys = naming(text: "MK-4", labels: ["indoor", "drawer", "car_keys", "key_fob"], barcodes: ["12345"])
        let result = keys.fallback
        #expect(result.title == "Car keys")
        #expect(result.aliases == ["key fob"])
        #expect(result.recognizedText == "MK-4\n12345")
        #expect(result.suggestedPlace == nil)
        #expect(naming(text: "123\nLens kit", labels: ["table"]).fallback.title == "Lens kit")
        let receipt = naming(text: "Receipt\nTotal ₹999", labels: ["table", "paper"]).fallback
        #expect(receipt.kind == .receipt)
        #expect(receipt.title == "Receipt")
        #expect(receipt.document?.amount == "₹999")
    }

    @Test func partialNamesStreamAndOnlyImageResultsCanSuggestLocations() async throws {
        let keys = naming(text: "", labels: ["key"])
        let partial = #"{"kind":"object","title":"Car keys"}"#
        let full = """
        {"kind":"object","title":"A photo of car keys","aliases":["key fob","keychain","ignition key"],
        "suggestedPlace":"hallway","suggestedSpot":"Top drawer"}
        """
        var drafts = [CaptureAnalysis]()
        let image = await keys.interpret(try stream(partial, full), base: keys.fallback, hasImage: true) {
            drafts.append($0)
        }
        #expect(drafts.first?.title == "Car keys")
        #expect(drafts.last?.aliases.count == 3)
        #expect(image?.title == "Car keys")
        #expect(image?.suggestedPlace == "Hallway")
        #expect(image?.suggestedSpot == "Top drawer")
        let text = await keys.interpret(try stream(full), base: keys.fallback, hasImage: false) { _ in }
        #expect(text != nil)
        #expect(text?.suggestedPlace == nil)
        #expect(text?.suggestedSpot == nil)
    }

    @Test func documentProposalsStayGroundedEvenInDrafts() async throws {
        let receipt = naming(text: "Receipt\nMerchant: Croma\nTotal ₹249.00")
        let unsupported = #"{"kind":"receipt","title":"$249.00 receipt"}"#
        let full = """
        {"kind":"receipt","title":"Croma receipt","aliases":["invoice","Other shop","$249.00"],
        "details":"Purchased at Other shop","merchant":"Other shop","amount":"$249.00","expiryDate":"2031-04-20"}
        """
        var drafts = [CaptureAnalysis]()
        let result = await receipt.interpret(try stream(unsupported, full), base: receipt.fallback, hasImage: true) {
            drafts.append($0)
        }
        #expect(drafts.map(\.title) == ["Croma receipt"])
        #expect(result?.details == "")
        #expect(result?.aliases == ["invoice"])
        #expect(result?.document == DocumentFacts(merchant: "Croma", amount: "₹249.00"))
    }

    @Test func interruptedGenerationDoesNotPromoteAPartial() async throws {
        let keys = naming(text: "", labels: ["keys"])
        let update = try GeneratedContent(json: #"{"kind":"object","title":"Car keys"}"#)
        let updates = AsyncThrowingStream<GeneratedContent, any Error> { output in
            output.yield(update)
            output.finish(throwing: CancellationError())
        }
        let result = await keys.interpret(updates, base: keys.fallback, hasImage: true) { _ in }
        #expect(result == nil)
    }

    @Test func blankImageStillFinishesOnce() async throws {
        let context = try #require(CGContext(data: nil, width: 320, height: 400, bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let image = try #require(context.makeImage())
        var sawRegions = false
        var sawDraft = false
        var finished = false
        for try await event in OnDeviceAnalyzer().analyze(image, knownPlaces: []) {
            #expect(!finished)
            switch event {
            case .textRegions: sawRegions = true
            case .draft(let draft):
                #expect(sawRegions)
                #expect(!draft.title.isEmpty)
                sawDraft = true
            case .finished(let result):
                #expect(sawDraft)
                #expect(!result.title.isEmpty)
                finished = true
            default: break
            }
        }
        #expect(finished)
    }
}
