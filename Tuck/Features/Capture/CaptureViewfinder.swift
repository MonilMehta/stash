import PhotosUI
import SwiftUI
import VisionKit

struct CaptureViewfinder: View {
    let camera: CaptureCamera
    let model: CaptureModel
    let startScan: () -> Void
    let load: (CaptureModel.Source, @escaping @MainActor () async throws -> CGImage) -> Void
    let close: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var selection: PhotosPickerItem?
    @State private var shutter = false
    @State private var showingProgress = false

    var body: some View {
        ZStack {
            if camera.status == .ready {
                CapturePreview(camera: camera, close: close)
                    .ignoresSafeArea()
                    .overlay { Theme.ink.opacity(shutter ? 0.48 : 0).allowsHitTesting(false).ignoresSafeArea() }
                controls
            } else if camera.status == .idle || camera.status == .starting {
                ProgressView().accessibilityLabel("Starting camera")
                controls
            } else {
                alternative
            }
        }
        .disabled(model.phase != .viewfinder)
        .overlay {
            if showingProgress {
                ProgressView("Opening photo…")
                    .padding(Theme.Space.l)
                    .background(.regularMaterial, in: .rect(cornerRadius: Theme.Radius.m))
                    .transition(.opacity)
            }
        }
        .task(id: model.phase) {
            // Keep the sample tray in place for fast loads. A library download
            // can take longer and needs visible feedback.
            guard model.phase == .loading else { showingProgress = false; return }
            do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            withAnimation(Motion.reduced) { showingProgress = true }
        }
        .onChange(of: selection) { _, item in
            guard let item else { return }
            selection = nil
            load(.library) { try await CaptureInput.image(picker: item) }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: shutter) { _, pressed in pressed }
        .task(id: shutter) {
            guard shutter else { return }
            try? await Task.sleep(for: .milliseconds(70))
            withAnimation(Motion.reduced) { shutter = false }
        }
    }

    private var controls: some View {
        VStack {
            Spacer()
            GlassEffectContainer(spacing: Theme.Space.l) {
                HStack {
                    photoPicker
                        .glassEffect(.regular.interactive(), in: .circle)
                    Spacer()
                    Button {
                        shutter = true
                        load(.camera) { try await CaptureInput.image(data: camera.takePhoto()) }
                    } label: {
                        ZStack {
                            Circle().fill(Theme.surface).padding(7)
                            Circle().strokeBorder(Theme.surface, lineWidth: 4)
                        }
                        .frame(width: 82, height: 82)
                        .shadow(color: Theme.ink.opacity(0.4), radius: 4, y: 2)
                        .environment(\.colorScheme, .light)
                        .contentShape(.circle)
                    }
                    .buttonStyle(CapturePress(scale: 0.86))
                    .disabled(camera.status != .ready)
                    .opacity(camera.status == .ready ? 1 : 0.4)
                    .accessibilityLabel("Take photo")
                    Spacer()
                    if VNDocumentCameraViewController.isSupported {
                        Button(action: startScan) {
                            Image(systemName: "doc.viewfinder")
                                .font(.title2).frame(width: 56, height: 56)
                                .contentShape(.circle)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .circle)
                        .disabled(camera.status != .ready)
                        .accessibilityLabel("Scan a document")
                    } else {
                        Color.clear.frame(width: 56, height: 56)
                    }
                }
            }
            .padding(.horizontal, Theme.Space.xl)
            .padding(.bottom, Theme.Space.l)
        }
    }

    private var photoPicker: some View {
        PhotosPicker(selection: $selection, matching: .images) {
            Image(systemName: "photo.on.rectangle")
                .font(.title2).frame(width: 56, height: 56)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Choose a photo")
    }

    private var alternative: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                VStack(spacing: Theme.Space.s) {
                    Text(camera.status == .denied ? "Camera access is off" : "What are you tucking away?")
                        .font(.display(.title)).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(instruction).foregroundStyle(Theme.inkSoft)
                }
                .padding(.horizontal, Theme.Space.l)
                .multilineTextAlignment(.center)

                if camera.status == .denied {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                } else if camera.status == .failed {
                    Button("Try the camera again") { Task { await camera.start() } }
                        .buttonStyle(.bordered).controlSize(.large)
                }

                PhotosPicker(selection: $selection, matching: .images) {
                    Text("Choose a photo").multilineTextAlignment(.center)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, Theme.Space.l)
                #if DEBUG && targetEnvironment(simulator)
                CaptureSamples { load(.library, $0) }
                #endif
            }
            .padding(.vertical, 64)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.always)
        .modifier(CaptureScrollDismiss(close: close))
    }

    private var instruction: String {
        switch camera.status {
        case .denied: "Allow camera access in Settings, or choose a photo from your library."
        case .failed: "The camera couldn’t start. Try again or choose a photo."
        default: "Choose a photo that shows the item and where you put it."
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
private struct CaptureSamples: View {
    let load: (@escaping @MainActor () async throws -> CGImage) -> Void
    @State private var samples: [(sample: SampleLibrary.Sample, image: CGImage)] = []

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            if !samples.isEmpty {
                Text("Or try a sample").font(.subheadline).foregroundStyle(Theme.inkSoft)
                ScrollView(.horizontal) {
                    HStack(spacing: Theme.Space.m) {
                        ForEach(samples, id: \.sample.file) { entry in
                            Button {
                                load { try await CaptureInput.image(sample: entry.image) }
                            } label: {
                                Image(decorative: entry.image, scale: 1)
                                    .resizable().scaledToFill()
                                    .frame(width: 104, height: 128)
                                    .clipShape(.rect(cornerRadius: Theme.Radius.s))
                            }
                            .buttonStyle(CapturePress())
                            .accessibilityLabel("Try \(entry.sample.title)")
                        }
                    }
                    .padding(.horizontal, Theme.Space.l)
                }
                .scrollIndicators(.hidden)
            }
        }
        .task {
            samples = SampleLibrary.samples.compactMap { sample in
                SampleLibrary.image(sample.file).map { (sample, $0) }
            }
        }
    }
}
#endif

struct CapturePress: ButtonStyle {
    var scale = 0.95
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(reduceMotion && configuration.isPressed ? 0.6 : 1)
            .scaleEffect(!reduceMotion && configuration.isPressed ? scale : 1)
            .animation(reduceMotion ? Motion.reduced : Motion.press, value: configuration.isPressed)
    }
}
