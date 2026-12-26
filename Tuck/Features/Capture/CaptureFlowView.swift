import SwiftData
import SwiftUI

struct CaptureFlowView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router
    @Environment(ItemStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Place.name) private var places: [Place]
    @State private var model = CaptureModel()
    @State private var camera = CaptureCamera()
    @State private var showingScanner = false
    @State private var scannedPage: UIImage?
    @State private var scanFailed = false
    @State private var confirmingDiscard = false
    @State private var position = ScrollPosition(edge: .top)
    @FocusState private var focus: CaptureField?

    private var needsCamera: Bool {
        scenePhase == .active && !showingScanner && scannedPage == nil &&
            (model.phase == .viewfinder || model.phase == .shutter)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.canvas.ignoresSafeArea()
            if let photo = model.photo {
                review(photo)
            } else {
                CaptureViewfinder(camera: camera, model: model, startScan: openScanner,
                                  load: load, close: close)
            }
            header
        }
        .tint(Theme.cobalt)
        .onChange(of: model.savedID) { _, id in
            if let id { prepareLanding(id) }
        }
        .interactiveDismissDisabled()
        .accessibilityAction(.escape, close)
        .confirmationDialog("Discard this photo?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard photo", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .alert(model.saving ? "Item saved" : "Try again", isPresented: errorPresented) {
            Button("OK") {
                if model.saving { dismiss() }
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .fullScreenCover(isPresented: $showingScanner, onDismiss: finishScan) {
            CaptureScanner { page in
                scannedPage = page
                showingScanner = false
            } onCancel: {
                showingScanner = false
            } onFailure: {
                scanFailed = true
                showingScanner = false
            }
        }
        .task(id: needsCamera) {
            if needsCamera { await camera.start() }
            else { await camera.stop() }
        }
        .onDisappear {
            Task { await camera.stop() }
            if !showingScanner { model.cancel() }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: model.phase) { _, new in new == .tucked }
    }

    private var errorPresented: Binding<Bool> {
        Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
    }

    private var header: some View {
        GlassEffectContainer {
            HStack {
                Button(action: close) {
                    Image(systemName: "xmark").font(.headline)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .frame(width: 46, height: 46).contentShape(.circle)
                }
                .accessibilityLabel("Close")
                .glassEffect(.regular.interactive(), in: .circle)

                Spacer()
                if camera.status == .ready, camera.hasTorch, model.photo == nil {
                    Button {
                        Task { await camera.toggleTorch() }
                    } label: {
                        Image(systemName: camera.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                            .font(.title3)
                            .frame(width: 46, height: 46).contentShape(.circle)
                    }
                    .accessibilityLabel(camera.torchOn ? "Turn off flashlight" : "Turn on flashlight")
                    .glassEffect(.regular.interactive(), in: .circle)
                } else if focus != nil {
                    Button("Done") { focus = nil }
                        .font(.headline)
                        .padding(.horizontal, Theme.Space.m).frame(minHeight: 46)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Theme.Space.m).padding(.top, Theme.Space.s)
        .opacity(model.saving ? 0 : 1)
        .animation(Motion.reduced, value: model.saving)
        .disabled(model.saving || model.isWriting)
    }

    private func review(_ photo: CGImage) -> some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let screen = CGSize(width: proxy.size.width, height: proxy.size.height + insets.top + insets.bottom)
            let top = insets.top + 54
            let pocket = insets.bottom + 92
            let stage = max(156, min(screen.width * 0.66, screen.height * 0.31))
            ZStack(alignment: .bottom) {
                CapturePocket(phase: model.phase, front: false).frame(height: pocket)
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: Theme.Space.s) {
                            CaptureHero(model: model, photo: photo, screen: screen, top: top,
                                        pocketY: screen.height - pocket + 48)
                                .frame(height: stage)
                            CaptureEditor(model: model, focus: $focus)
                        }
                        .padding(.top, Theme.Space.s)
                    }
                    .padding(.top, top - Theme.Space.s)
                    .scrollPosition($position)
                    .scrollDismissesKeyboard(.interactively)
                    .scrollBounceBehavior(.always)
                    .scrollClipDisabled(model.phase == .frozen || model.phase == .printing || model.saving)
                    .modifier(CaptureScrollDismiss(close: close))
                    .onChange(of: model.isWriting) { _, writing in
                        if writing {
                            withAnimation(reduceMotion ? nil : Motion.press) { position.scrollTo(edge: .top) }
                        }
                    }

                    Button(action: save) {
                        Text("Tuck it away")
                            .opacity(model.isWriting ? 0 : 1)
                            .overlay { if model.isWriting { ProgressView().tint(Theme.white) } }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!model.canSave)
                    .padding(.horizontal, Theme.Space.l)
                    .padding(.top, Theme.Space.s)
                    .padding(.bottom, insets.bottom + Theme.Space.s)
                    .opacity(model.phase == .editing ? 1 : 0)
                    .animation(Motion.reduced, value: model.phase)
                }
                CapturePocket(phase: model.phase, front: true).frame(height: pocket)
            }
            .frame(width: screen.width, height: screen.height)
            .offset(y: -insets.top)
            .allowsHitTesting(!model.saving && !model.isWriting)
        }
    }

    private func openScanner() {
        Task {
            await camera.stop()
            guard router.isCapturing, model.phase == .viewfinder else { return }
            showingScanner = true
        }
    }

    private func finishScan() {
        if scanFailed {
            scanFailed = false
            model.errorMessage = "Couldn’t scan the page. Try again or take a photo."
        }
        guard let page = scannedPage else { return }
        load(.scanner) { try await CaptureInput.image(scan: page) }
        scannedPage = nil
    }

    private func load(_ source: CaptureModel.Source, image: @escaping @MainActor () async throws -> CGImage) {
        let names = places.map { (name: $0.name, uses: $0.items.count) }
            .sorted { $0.uses > $1.uses }.map(\.name)
        model.load(from: source, analyzer: services.analyzer, places: names, image: image)
    }

    private func save() {
        focus = nil
        Task {
            guard model.canSave else { return }
            await model.save(to: store, reduceMotion: reduceMotion)
            guard model.saving, model.errorMessage == nil else { return }
            if !reduceMotion { try? await Task.sleep(for: .milliseconds(80)) }
            dismiss()
        }
    }

    private func close() {
        guard !model.saving, !model.isWriting else { return }
        if model.photo != nil || model.phase == .loading {
            focus = nil
            confirmingDiscard = true
        } else {
            dismiss()
        }
    }

    private func prepareLanding(_ id: UUID) {
        router.justAdded = id
        router.isSearching = false
        router.path.removeAll()
    }

    private func dismiss() {
        model.cancel()
        if let id = model.savedID { prepareLanding(id) }
        router.isCapturing = false
    }
}

/// Use the scroll view's own tracking and spring. Only a pull past its top
/// edge can dismiss, so scrolling back through the fields doesn't discard.
struct CaptureScrollDismiss: ViewModifier {
    let close: () -> Void

    func body(content: Content) -> some View {
        content.onScrollPhaseChange { old, new, context in
            guard old == .interacting, new != .interacting else { return }
            let scroll = context.geometry
            if scroll.contentOffset.y + scroll.contentInsets.top < -64 { close() }
        }
    }
}
