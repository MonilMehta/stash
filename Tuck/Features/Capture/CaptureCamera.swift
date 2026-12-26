import AVFoundation
import SwiftUI

@MainActor @Observable
final class CaptureCamera {
    enum Status: Equatable {
        case idle, starting, ready, denied, unavailable, failed
    }

    private(set) var status = Status.idle
    private(set) var hasTorch = false
    private(set) var torchOn = false
    fileprivate private(set) var zoom: CGFloat = 1
    fileprivate let preview: AVCaptureVideoPreviewLayer

    private let hardware: CameraHardware
    private var zoomRange: ClosedRange<CGFloat> = 1...1
    private var generation = 0

    init() {
        // The preview must retain the same non-Sendable session as the actor.
        // Attach once before handoff. Only CameraHardware ever drives the session.
        nonisolated(unsafe) let session = AVCaptureSession()
        preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        hardware = CameraHardware(session: session)
    }

    func start() async {
        #if targetEnvironment(simulator)
        status = .unavailable
        #else
        await startDevice()
        #endif
    }

    private func startDevice() async {
        guard status != .ready else { return }
        generation += 1
        let request = generation
        status = .starting
        let granted: Bool
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: granted = true
        case .notDetermined: granted = await AVCaptureDevice.requestAccess(for: .video)
        default: granted = false
        }
        // The permission prompt can move the app out of the active scene.
        guard generation == request, !Task.isCancelled else { return }
        guard granted else { status = .denied; return }
        do {
            let capabilities = try await hardware.start()
            guard generation == request else { return }
            guard !Task.isCancelled else { await stop(); return }
            if let connection = preview.connection, connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            hasTorch = capabilities.hasTorch
            zoomRange = capabilities.range
            zoom = capabilities.zoom
            status = .ready
        } catch CameraFailure.noDevice {
            if generation == request { status = .unavailable }
        } catch {
            if generation == request { status = .failed }
        }
    }

    func stop() async {
        generation += 1
        status = .idle
        hasTorch = false
        torchOn = false
        await hardware.stop()
    }

    func toggleTorch() async {
        guard status == .ready, hasTorch else { return }
        let isOn = await hardware.toggleTorch()
        if status == .ready { torchOn = isOn }
    }

    func takePhoto() async throws -> Data {
        guard status == .ready else { throw CameraFailure.notReady }
        return try await hardware.takePhoto()
    }

    fileprivate func focus(at point: CGPoint) {
        let target = preview.captureDevicePointConverted(fromLayerPoint: point)
        Task { await hardware.focus(at: target) }
    }

    fileprivate func setZoom(_ value: CGFloat) {
        let factor = min(max(value, zoomRange.lowerBound), zoomRange.upperBound)
        guard status == .ready, zoom != factor else { return }
        zoom = factor
        Task { await hardware.setZoom(factor) }
    }
}

private nonisolated enum CameraFailure: Error {
    case noDevice, notReady, missingPhoto
}

// Session configuration and synchronous start/stop run serially off the UI thread.
private actor CameraHardware {
    private let queue = DispatchSerialQueue(label: "app.tuck.camera", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let session: AVCaptureSession
    private let output = AVCapturePhotoOutput()
    private var device: AVCaptureDevice?
    private var pendingPhoto: CameraPhotoDelegate?

    init(session: sending AVCaptureSession) {
        self.session = session
    }

    func start() throws -> (hasTorch: Bool, range: ClosedRange<CGFloat>, zoom: CGFloat) {
        if device == nil { try configure() }
        guard let device else { throw CameraFailure.noDevice }
        if !session.isRunning { session.startRunning() }
        guard session.isRunning else { throw CameraFailure.notReady }
        return (device.hasTorch && device.isTorchAvailable,
                device.minAvailableVideoZoomFactor...device.maxAvailableVideoZoomFactor,
                device.videoZoomFactor)
    }

    private func configure() throws {
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        else { throw CameraFailure.noDevice }
        let input = try AVCaptureDeviceInput(device: camera)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if session.canSetSessionPreset(.photo) { session.sessionPreset = .photo }
        guard session.canAddInput(input) else { throw CameraFailure.notReady }
        session.addInput(input)
        guard session.canAddOutput(output) else {
            session.removeInput(input)
            throw CameraFailure.notReady
        }
        session.addOutput(output)
        if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        device = camera
    }

    func stop() {
        if device?.torchMode == .on { _ = toggleTorch() }
        if session.isRunning { session.stopRunning() }
    }

    func takePhoto() async throws -> Data {
        guard pendingPhoto == nil, session.isRunning, output.connection(with: .video)?.isActive == true
        else { throw CameraFailure.notReady }
        defer { pendingPhoto = nil }
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = CameraPhotoDelegate(continuation)
            pendingPhoto = delegate
            output.capturePhoto(with: AVCapturePhotoSettings(), delegate: delegate)
        }
    }

    private func adjust(_ change: (AVCaptureDevice) -> Void) {
        guard session.isRunning, let device, (try? device.lockForConfiguration()) != nil else { return }
        defer { device.unlockForConfiguration() }
        change(device)
    }

    func toggleTorch() -> Bool {
        adjust { camera in
            let mode: AVCaptureDevice.TorchMode = camera.torchMode == .on ? .off : .on
            if camera.isTorchAvailable, camera.isTorchModeSupported(mode) { camera.torchMode = mode }
        }
        return device?.torchMode == .on
    }

    func setZoom(_ factor: CGFloat) {
        adjust { camera in
            camera.videoZoomFactor = min(max(factor, camera.minAvailableVideoZoomFactor),
                                         camera.maxAvailableVideoZoomFactor)
        }
    }

    func focus(at point: CGPoint) {
        adjust { camera in
            if camera.isFocusPointOfInterestSupported, camera.isFocusModeSupported(.continuousAutoFocus) {
                camera.focusPointOfInterest = point
                camera.focusMode = .continuousAutoFocus
            }
            if camera.isExposurePointOfInterestSupported, camera.isExposureModeSupported(.continuousAutoExposure) {
                camera.exposurePointOfInterest = point
                camera.exposureMode = .continuousAutoExposure
            }
        }
    }
}

// AVFoundation serializes these callbacks. Only the terminal callback resumes the caller,
// including when the session is interrupted before a processed photo arrives.
private nonisolated final class CameraPhotoDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let continuation: CheckedContinuation<Data, any Error>
    private var data: Data?
    private var processingError: (any Error)?

    init(_ continuation: CheckedContinuation<Data, any Error>) {
        self.continuation = continuation
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
        data = photo.fileDataRepresentation()
        processingError = error
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: (any Error)?) {
        if let data {
            continuation.resume(returning: data)
        } else {
            continuation.resume(throwing: error ?? processingError ?? CameraFailure.missingPhoto)
        }
    }
}

struct CapturePreview: View {
    let camera: CaptureCamera
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState(resetTransaction: Transaction(animation: Motion.snappy))
    private var interaction = Interaction()
    @State private var focusPoint: CGPoint?

    private struct Interaction {
        var pinchStart: CGFloat?
        var pull: CGFloat = 0
    }

    var body: some View {
        CameraLayer(preview: camera.preview)
            .contentShape(.rect)
            .onTapGesture { point in focus(at: point) }
            .simultaneousGesture(cameraGesture)
            .overlay {
                if let focusPoint {
                    RoundedRectangle(cornerRadius: Theme.Radius.s)
                        .stroke(Theme.surface, lineWidth: 2)
                        .shadow(color: Theme.ink, radius: 2)
                        .frame(width: 68, height: 68)
                        .position(focusPoint)
                        .allowsHitTesting(false)
                        .transition(reduceMotion ? .opacity : .scale(scale: 1.35).combined(with: .opacity))
                }
            }
            .task(id: focusPoint) {
                guard focusPoint != nil else { return }
                do { try await Task.sleep(for: .milliseconds(700)) } catch { return }
                withAnimation(Motion.reduced) { focusPoint = nil }
            }
            .offset(y: reduceMotion ? 0 : interaction.pull)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Viewfinder")
            .accessibilityValue("Zoom \(camera.zoom, specifier: "%.1f") times")
            .accessibilityHint("Double-tap to focus in the center.")
            .accessibilityAction {
                let bounds = camera.preview.bounds
                focus(at: CGPoint(x: bounds.midX, y: bounds.midY))
            }
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: camera.setZoom(camera.zoom + 0.5)
                case .decrement: camera.setZoom(camera.zoom - 0.5)
                @unknown default: break
                }
            }
    }

    // Once two fingers start zooming, the same gesture can't dismiss the scene.
    private var cameraGesture: some Gesture {
        MagnifyGesture().simultaneously(with: DragGesture(coordinateSpace: .global))
            .updating($interaction) { value, state, transaction in
                transaction.isContinuous = true
                if value.first != nil, state.pinchStart == nil { state.pinchStart = camera.zoom }
                let drag = value.second?.translation ?? .zero
                state.pull = state.pinchStart == nil && drag.height > abs(drag.width) ? drag.height : 0
            }
            .onChanged { value in
                if let pinch = value.first {
                    camera.setZoom((interaction.pinchStart ?? camera.zoom) * pinch.magnification)
                }
            }
            .onEnded { value in
                guard value.first == nil, interaction.pinchStart == nil, let drag = value.second,
                      drag.translation.height > max(30, abs(drag.translation.width)),
                      drag.predictedEndTranslation.height > 140 else { return }
                close()
            }
    }

    private func focus(at point: CGPoint) {
        guard camera.status == .ready else { return }
        camera.focus(at: point)
        withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) { focusPoint = point }
    }
}

private struct CameraLayer: UIViewRepresentable {
    let preview: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> Host {
        let view = Host()
        view.preview = preview
        view.layer.addSublayer(preview)
        return view
    }

    func updateUIView(_ uiView: Host, context: Context) {}

    final class Host: UIView {
        weak var preview: AVCaptureVideoPreviewLayer?

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            preview?.frame = bounds
            CATransaction.commit()
        }
    }
}
