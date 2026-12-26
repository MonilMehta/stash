import SwiftUI

/// The viewfinder-sized still, the print and the receding background are one image.
/// The stage's origin is just below the top safe area, inside the review scroll view.
struct CaptureHero: View {
    let model: CaptureModel
    let photo: CGImage
    let screen: CGSize
    let top: CGFloat
    let pocketY: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var flying: Bool { model.phase == .tucking || model.phase == .tucked }
    private var lifted: Bool { model.phase == .editing || model.saving }
    private var scanning: Bool { model.phase == .printing || model.phase == .scanning }
    private var angle: Double {
        let image = model.cutout?.image ?? photo
        let seed = image.width &* 31 &+ image.height
        return (seed.isMultiple(of: 2) ? 1 : -1) * (2.5 + Double(seed % 7) / 3)
    }

    var body: some View {
        GeometryReader { stage in
            let size = stage.size
            let print = fit(photo, in: CGSize(width: size.width * 0.72, height: size.height - 26))
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            ZStack {
                still(print: print, center: center)
                if let cutout = model.cutout, model.phase != .frozen {
                    sticker(cutout, print: print, center: center, size: size)
                }
            }
            .frame(width: size.width, height: size.height)
            .scaleEffect(!reduceMotion && flying ? 0.2 : 1)
            .offset(y: !reduceMotion && flying ? pocketY - top - center.y : 0)
            .opacity(model.phase == .tucked || (flying && reduceMotion) ? 0 : 1)
            .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: flying)
            .animation(reduceMotion ? Motion.reduced : Motion.settle, value: lifted)
            .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: model.phase == .frozen)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.cutout != nil && lifted ? "Item sticker" : "Captured photo")
        .task { await model.makePrint() }
        .task(id: model.readyToReveal) {
            guard model.readyToReveal else { return }
            // Present the cutout at its registered size before moving it.
            do { try await Task.sleep(for: .milliseconds(34)) } catch { return }
            model.reveal()
        }
        .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.8), trigger: model.phase) { _, new in
            new == .editing && model.cutout != nil
        }
    }

    private func still(print: CGSize, center: CGPoint) -> some View {
        let frozen = model.phase == .frozen
        let full = frozen && !reduceMotion
        let behind = lifted && model.cutout != nil
        let size = full ? fit(photo, in: screen, fill: true) : print
        let position = full ? CGPoint(x: screen.width / 2, y: screen.height / 2 - top) : center
        return Image(decorative: photo, scale: 1)
            .resizable()
            .frame(width: size.width, height: size.height)
            .overlay { ScanOverlay(regions: model.regions, isActive: scanning && !reduceMotion) }
            .clipShape(.rect(cornerRadius: full ? 0 : 9))
            .padding(full ? 0 : 7)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.m - 4))
            .shadow(color: Theme.ink.opacity(full ? 0 : 0.15), radius: 10, y: 6)
            .rotationEffect(.degrees(reduceMotion || !lifted ? 0 : behind ? -angle * 1.6 : angle))
            .scaleEffect(reduceMotion || !lifted ? 1 : behind ? 0.82 : 1.045)
            .opacity(frozen && reduceMotion ? 0 : behind ? 0.16 : 1)
            .position(position)
    }

    private func sticker(_ cutout: CaptureModel.Cutout, print: CGSize,
                         center: CGPoint, size: CGSize) -> some View {
        // Both the OCR boxes and the cutout frame use a top-left origin in the
        // upright image. The seven-point print border is outside that image.
        let frame = cutout.frame
        let origin = CGPoint(x: center.x + (frame.midX - 0.5) * print.width,
                             y: center.y + (frame.midY - 0.5) * print.height)
        let source = CGSize(width: frame.width * print.width, height: frame.height * print.height)
        let target = fit(cutout.image, in: CGSize(width: size.width * 0.81, height: size.height - 8))
        let centered = lifted || reduceMotion
        return StickerImage(image: UIImage(cgImage: cutout.image))
            .frame(width: centered ? target.width : source.width, height: centered ? target.height : source.height)
            .rotationEffect(.degrees(lifted && !reduceMotion ? angle : 0))
            .opacity(lifted || (model.phase == .scanning && !reduceMotion) ? 1 : 0)
            .position(centered ? center : origin)
    }

    private func fit(_ image: CGImage, in bounds: CGSize, fill: Bool = false) -> CGSize {
        let width = CGFloat(image.width), height = CGFloat(image.height)
        let x = bounds.width / width, y = bounds.height / height
        let scale = fill ? max(x, y) : min(x, y)
        return CGSize(width: width * scale, height: height * scale)
    }
}

struct CapturePocket: View {
    let phase: CaptureModel.Phase
    let front: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var open: Bool { phase == .folding || phase == .tucking }
    var body: some View {
        ZStack(alignment: .top) {
            if front {
                UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14)
                    .fill(Theme.cobaltFill)
                    .overlay(alignment: .top) {
                        GeometryReader { pocket in
                            Path { path in
                                path.move(to: .zero)
                                path.addLine(to: CGPoint(x: pocket.size.width, y: 0))
                            }
                            .stroke(Theme.surface.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                        }
                        .padding(.top, 12).padding(.horizontal, 14)
                    }
            } else {
                Capsule()
                    .fill(Theme.ink)
                    .environment(\.colorScheme, .light)
                    .frame(height: 32)
                    .scaleEffect(x: 1, y: reduceMotion || open ? 1 : 0.04)
                    .offset(y: -16)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, Theme.Space.l)
        .offset(y: reduceMotion || open || phase == .tucked ? 0 : 160)
        .opacity(open || phase == .tucked ? 1 : 0)
        .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: phase)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
