import SwiftUI

// Baseline versions. The signatures are the contract; the design-system owner upgrades the insides.

/// An item as a die-cut sticker, falling back to a rounded photo when there is no cutout.
struct StickerView: View {
    let photoFile: String
    let stickerFile: String?
    var maxPixel: CGFloat = 500
    @State private var image: UIImage?

    init(item: Item, maxPixel: CGFloat = 500) {
        photoFile = item.photoFile
        stickerFile = item.stickerFile
        self.maxPixel = maxPixel
    }

    var body: some View {
        ZStack {
            if let image {
                StickerImage(image: image, isCutout: stickerFile != nil)
            } else {
                RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.sunken)
            }
        }
        .task(id: stickerFile ?? photoFile) {
            image = await ImageStore.shared.thumbnail(stickerFile ?? photoFile, maxPixel: maxPixel)
        }
    }
}

/// Same look from an in-memory image (used during capture).
struct StickerImage: View {
    let image: UIImage
    var isCutout = true

    var body: some View {
        Image(uiImage: image).resizable().scaledToFit()
            .clipShape(.rect(cornerRadius: isCutout ? 0 : Theme.Radius.m))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 5)
    }
}

/// Butter luggage tag. Only ever used for locations.
struct PlaceTag: View {
    let text: String
    var symbol: String = "mappin"

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(Theme.onButter)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Theme.butter, in: .capsule)
    }
}

/// Main call to action: cobalt, full width.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Theme.cobaltFill, in: .capsule)
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// For tappable cards, chips and stickers.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.95
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// Scanning light that sweeps a photo while it is being read. `regions` are normalised text boxes.
struct ScanOverlay: View {
    var regions: [CGRect]
    var isActive: Bool
    var body: some View { Color.clear }
}

extension View {
    /// Staggered entrance for list and grid children.
    func arrive(index: Int) -> some View { self }
    /// One-shot glint across a surface each time `trigger` changes.
    func glint(trigger: some Equatable) -> some View { self }
}
