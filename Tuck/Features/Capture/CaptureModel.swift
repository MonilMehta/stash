import CoreGraphics
import Foundation
import Observation

@Observable
final class CaptureModel {
    enum Phase {
        case viewfinder, shutter, loading, frozen, printing, scanning, editing, folding, tucking, tucked
    }

    enum Source { case camera, library, scanner }

    struct Cutout {
        let image: CGImage
        let frame: CGRect
    }

    private(set) var phase = Phase.viewfinder
    private(set) var photo: CGImage?
    private(set) var cutout: Cutout?
    private(set) var regions: [CGRect] = []
    private(set) var reading = false
    private(set) var readingFailed = false
    private(set) var draft = CaptureAnalysis.empty
    private(set) var knownPlaces: [String] = []
    private(set) var isWriting = false
    private(set) var savedID: UUID?
    var errorMessage: String?
    var wantsReminder = false

    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var analysisTask: Task<Void, Never>?
    private var scanned = false

    var saving: Bool { savedID != nil }
    // The first draft follows the cutout decision and contains the OCR and a usable name.
    var readyToReveal: Bool { phase == .scanning && (!draft.title.isEmpty || !reading) }
    var canSave: Bool { phase == .editing && !isWriting && !title.trimmed.isEmpty }

    // Nil means untouched. An empty string (or a deliberately removed date)
    // is an edit too, even if the analyzer later supplies a better guess.
    private var editedTitle: String?
    private var editedKind: ItemKind?
    private var editedPlace: String?
    private var editedSpot: String?
    private var editedMerchant: String?
    private var editedAmount: String?
    private var editedExpiry: Date?
    private var changedExpiry = false

    var title: String {
        get { editedTitle ?? draft.title }
        set { editedTitle = newValue }
    }
    var titleEdited: Bool { editedTitle != nil }
    var kind: ItemKind {
        get { editedKind ?? (scanned && !draft.kind.isPaper ? .document : draft.kind) }
        set { editedKind = newValue }
    }
    var place: String {
        get { editedPlace ?? draft.suggestedPlace ?? "" }
        set { editedPlace = newValue }
    }
    var spot: String {
        get {
            if let editedSpot { return editedSpot }
            guard let suggestedPlace = draft.suggestedPlace,
                  place.trimmed.localizedCaseInsensitiveCompare(suggestedPlace) == .orderedSame else { return "" }
            return draft.suggestedSpot ?? ""
        }
        set { editedSpot = newValue }
    }
    var merchant: String {
        get { editedMerchant ?? draft.document?.merchant ?? "" }
        set { editedMerchant = newValue }
    }
    var amount: String {
        get { editedAmount ?? draft.document?.amount ?? "" }
        set { editedAmount = newValue }
    }
    var expiry: Date? {
        get { changedExpiry ? editedExpiry : draft.document?.expiryDate }
        set {
            changedExpiry = true
            editedExpiry = newValue
            if newValue == nil { wantsReminder = false }
        }
    }

    var analysisForSave: CaptureAnalysis {
        var result = draft
        result.title = title.trimmed
        result.kind = kind
        if kind.isPaper || draft.document != nil || editedMerchant != nil || editedAmount != nil || changedExpiry {
            result.document = DocumentFacts(
                merchant: merchant.trimmed.isEmpty ? nil : merchant.trimmed,
                amount: amount.trimmed.isEmpty ? nil : amount.trimmed,
                purchaseDate: draft.document?.purchaseDate, expiryDate: expiry
            )
        }
        return result
    }

    // Dates represent calendar days. Avoid a midnight alert or a reminder in the past.
    func reminder(now: Date = .now, calendar: Calendar = .current) -> (days: Int, date: Date)? {
        guard let expiry, let morning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: expiry)
        else { return nil }
        for days in [30, 3, 0] {
            if let date = calendar.date(byAdding: .day, value: -days, to: morning), date > now {
                return (days, date)
            }
        }
        return nil
    }

    func load(from source: Source, analyzer: any PhotoAnalyzing, places: [String],
              image: @escaping @MainActor () async throws -> CGImage) {
        guard phase == .viewfinder else { return }
        scanned = source == .scanner
        knownPlaces = places
        phase = source == .camera ? .shutter : .loading
        loadTask = Task { [weak self] in
            do {
                let photo = try await image()
                guard !Task.isCancelled, let self else { return }
                self.photo = photo
                phase = .frozen
                reading = true
                analyze(photo, using: analyzer, places: places)
            } catch {
                guard !Task.isCancelled else { return }
                self?.phase = .viewfinder
                self?.errorMessage = source == .camera
                    ? "Couldn’t take the photo. Try again or choose a photo."
                    : "Couldn’t open the photo. Try again or choose another photo."
            }
        }
    }

    private func analyze(_ image: CGImage, using analyzer: any PhotoAnalyzing, places: [String]) {
        analysisTask = Task { [weak self] in
            defer { self?.reading = false }
            do {
                for try await event in analyzer.analyze(image, knownPlaces: places) {
                    guard !Task.isCancelled, let self else { return }
                    switch event {
                    case .textRegions(let boxes): regions = boxes
                    case .sticker(let image, let frame):
                        if !frame.isEmpty { cutout = Cutout(image: image, frame: frame) }
                    case .draft(let analysis): draft = analysis
                    case .finished(let analysis):
                        draft = analysis
                        return
                    }
                }
            } catch {
                if !Task.isCancelled { self?.readingFailed = true }
            }
        }
    }

    func makePrint(reduceMotion: Bool) async {
        // Give the still a frame at preview scale, then let the print settle.
        do {
            if phase == .frozen {
                if !reduceMotion { try await Task.sleep(for: .milliseconds(55)) }
                guard phase == .frozen else { return }
                phase = .printing
            }
            guard phase == .printing else { return }
            if !reduceMotion { try await Task.sleep(for: .milliseconds(160)) }
            if phase == .printing { phase = .scanning }
        } catch {}
    }

    func reveal() {
        if readyToReveal { phase = .editing }
    }

    func cancel() {
        loadTask?.cancel()
        analysisTask?.cancel()
    }

    func save(to store: ItemStore, reduceMotion: Bool) async {
        guard let photo, canSave else { return }
        // Freeze the reviewed fields while compression runs off the main actor.
        // Keep the editor in place until the item has been committed.
        isWriting = true
        errorMessage = nil
        cancel()
        let item: Item
        do {
            item = try await store.addFromCapture(photo: photo, sticker: cutout?.image, analysis: analysisForSave,
                                                  placeName: place, spot: spot)
        } catch {
            isWriting = false
            errorMessage = "Couldn’t save this photo. Check your free space and try again."
            return
        }
        isWriting = false
        savedID = item.id
        phase = .folding
        if !reduceMotion { try? await Task.sleep(for: .milliseconds(160)) }
        phase = .tucking
        if !reduceMotion { try? await Task.sleep(for: .milliseconds(360)) }
        phase = .tucked

        if wantsReminder, let reminder = reminder() {
            do {
                let enabled = try await store.addReminder(to: item, title: item.title, date: reminder.date)
                if !enabled {
                    errorMessage = "Your reminder is saved in Stash. Turn on notifications in Settings to get an alert."
                }
            } catch {
                errorMessage = "Your item is saved. Open it to add the reminder again."
            }
        }
    }
}
