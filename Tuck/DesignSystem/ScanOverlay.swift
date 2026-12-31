import SwiftUI

/// Use over the displayed image bounds. Regions follow AnalysisEvent's top-left origin.
struct ScanOverlay: View {
    static let sweepDuration = 0.62
    var regions: [CGRect]
    var isActive: Bool

    var body: some View {
        Color.clear
            .modifier(PhotoScan(isActive: isActive, regions: regions, refracts: false))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Apply directly to the scaled photo, before adding any outer frame or clip.
    func scanning(_ isActive: Bool, regions: [CGRect]) -> some View {
        modifier(PhotoScan(isActive: isActive, regions: regions, refracts: true))
    }
}

private struct PhotoScan: ViewModifier {
    var isActive: Bool
    var regions: [CGRect]
    var refracts: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var start: Date?

    func body(content: Content) -> some View {
        let running = isActive && !reduceMotion && scenePhase == .active
        let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
        let boxes = regions.map { $0.intersection(unit) }.filter { !$0.isEmpty }

        // One clock drives the lens, light and OCR strokes. Only the effect ticks.
        TimelineView(.animation(paused: !running)) { tick in
            let elapsed = max(0, tick.date.timeIntervalSince(start ?? tick.date))
            // Let the last trace fade off the bottom before wrapping around.
            let duration = ScanOverlay.sweepDuration
            let phase = CGFloat(elapsed.truncatingRemainder(dividingBy: duration + 0.32) / duration) - 0.035
            content
                .distortionEffect(
                    ShaderLibrary.default.tuckScanRefraction(.boundingRect, .float(phase)),
                    maxSampleOffset: CGSize(width: 0, height: 2),
                    isEnabled: refracts && running
                )
                .overlay {
                    ZStack {
                        if isActive {
                            ScanMarks(regions: boxes, phase: phase, still: reduceMotion)
                                .transition(.opacity)
                        }
                    }
                    .animation(Motion.reduced, value: isActive)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
        }
        .onChange(of: running, initial: true) {
            start = running ? .now : nil
        }
    }
}

private struct ScanMarks: View {
    var regions: [CGRect]
    var phase: CGFloat
    var still: Bool

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            if still {
                context.fill(Path(bounds), with: .color(Theme.accent.opacity(0.08)))
            } else {
                let head = phase * size.height
                let strip = CGRect(x: 0, y: head - 72, width: size.width, height: 100)
                let light = ShaderLibrary.default.tuckScanLight(
                    .float(size.width), .float(head), .color(Theme.accentFill), .color(Theme.white)
                )
                if strip.intersects(bounds) {
                    context.fill(Path(strip.intersection(bounds)), with: .shader(light, bounds: bounds))
                }
            }

            let scale = CGAffineTransform(scaleX: size.width, y: size.height)
            for region in regions {
                // Thin lines still get enough time to trace visibly.
                let distance = phase - region.minY + 0.02
                let span = max(0.10, region.height + 0.02)
                guard still || (distance > 0 && distance < span + 0.24) else { continue }
                let progress = still ? 1 : min(1, distance / span)
                let fade = still ? 0.8 : min(1, (span + 0.24 - distance) / 0.20)
                let rect = region.applying(scale).insetBy(dx: -2, dy: -1).intersection(bounds)
                let path = Path(roundedRect: rect, cornerRadius: min(4, rect.height / 3))
                    .trimmedPath(from: 0, to: progress)
                context.opacity = fade
                context.stroke(path, with: .color(Theme.white.opacity(0.8)), lineWidth: 2.5)
                context.stroke(path, with: .color(Theme.accentFill), lineWidth: 1.25)
            }
        }
        .clipped()
    }
}

#Preview("Scanning a photo and overlaying a preview") {
    @Previewable @State var scanning = true
    let boxes = [
        CGRect(x: 0.10, y: 0.22, width: 0.52, height: 0.10),
        CGRect(x: 0.10, y: 0.45, width: 0.77, height: 0.10),
        CGRect(x: 0.10, y: 0.66, width: 0.63, height: 0.10)
    ]
    let note = Canvas { context, size in
        for box in boxes {
            let rect = box.applying(CGAffineTransform(scaleX: size.width, y: size.height))
            context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(Theme.inkSoft))
        }
    }
    .background(Theme.surface)
    .aspectRatio(1.6, contentMode: .fit)

    VStack(spacing: Theme.Space.m) {
        note.scanning(scanning, regions: boxes)
        note.overlay { ScanOverlay(regions: boxes, isActive: scanning) }
        Toggle("Scan", isOn: $scanning)
    }
    .padding()
    .background(Theme.canvas)
}
