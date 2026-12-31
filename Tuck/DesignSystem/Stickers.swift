import SwiftUI

extension Item {
    var stickerTilt: Angle {
        let seed = id.uuid.0
        let degrees = 1.5 + Double(seed >> 1) / 48
        return .degrees(seed.isMultiple(of: 2) ? degrees : -degrees)
    }
}

/// An item keeps the same slight rotation across launches and between screens.
struct StickerView: View {
    let photoFile: String
    let stickerFile: String?
    var maxPixel: CGFloat = 500
    private let title: String
    private let tilt: Angle
    @State private var image: UIImage?
    @State private var isCutout = false
    @State private var unavailable = false
    @Environment(Splash.self) private var splash: Splash?

    init(item: Item, maxPixel: CGFloat = 500) {
        photoFile = item.photoFile
        stickerFile = item.stickerFile
        self.maxPixel = maxPixel
        title = item.title
        tilt = item.stickerTilt
    }

    private struct Request: Equatable {
        let photo: String
        let sticker: String?
        let pixels: CGFloat
    }

    var body: some View {
        let request = Request(photo: photoFile, sticker: stickerFile, pixels: maxPixel)
        ZStack {
            if let image {
                StickerImage(image: image, isCutout: isCutout)
                    .rotationEffect(tilt)
                    .transition(.opacity)
            } else {
                RoundedRectangle(cornerRadius: Theme.Radius.s)
                    .fill(Theme.sunken)
                    .overlay {
                        if unavailable {
                            Image(systemName: "photo.badge.exclamationmark")
                                .foregroundStyle(Theme.inkSoft)
                        }
                    }
                    .transition(.opacity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unavailable ? Text("\(title), photo unavailable") : Text(title))
        .task(id: request) {
            let store = ImageStore.shared
            var loaded: UIImage?
            if let file = request.sticker {
                loaded = await store.thumbnail(file, maxPixel: request.pixels)
            }
            let cutout = loaded != nil
            if !cutout && !Task.isCancelled {
                loaded = await store.thumbnail(request.photo, maxPixel: request.pixels)
            }
            guard !Task.isCancelled else { return }
            withAnimation(splash == nil ? Motion.reduced : splash?.artworkFade) {
                image = loaded
                isCutout = cutout
                unavailable = loaded == nil
            }
        }
    }
}

/// Same look from an in-memory image (used during capture).
struct StickerImage: View {
    let image: UIImage
    var isCutout = true

    var body: some View {
        let picture = Image(uiImage: image).resizable().scaledToFit()
        if isCutout {
            // Size from the original. The artwork, including its bleed, must never
            // change the proposal and trigger another rasterization.
            picture.hidden()
                .overlay {
                    GeometryReader { geometry in
                        DieCut(image: image, size: geometry.size)
                    }
                }
                .padding(StickerSpec.rim)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Cutout")
        } else {
            picture
                .clipShape(.rect(cornerRadius: 5))
                .padding(3)
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Theme.paper)
                        .shadow(color: Theme.shadow.opacity(0.15), radius: 0.5, y: 1)
                        .shadow(color: Theme.shadow.opacity(0.19), radius: 4, y: 3)
                }
                .accessibilityLabel("Photo")
        }
    }
}

private struct DieCut: View {
    let image: UIImage
    let size: CGSize
    @Environment(\.self) private var environment
    @Environment(Splash.self) private var splash: Splash?
    @State private var artwork: UIImage?

    private struct Request: Equatable {
        let source: ObjectIdentifier
        let orientation: UIImage.Orientation
        let spec: StickerSpec
    }

    var body: some View {
        let spec = StickerSpec(
            length: Int(max(size.width, size.height).rounded()),
            scale: environment.displayScale,
            paper: Theme.paper.resolve(in: environment),
            edge: Theme.paperEdge.resolve(in: environment),
            shadow: Theme.shadow.opacity(0.28).resolve(in: environment)
        )
        // Capture may wrap the same CGImage in a new UIImage on each analysis event.
        let source = image.cgImage.map(ObjectIdentifier.init) ?? ObjectIdentifier(image)
        let request = Request(source: source, orientation: image.imageOrientation, spec: spec)
        ZStack {
            if let artwork {
                Image(uiImage: artwork)
                    .resizable()
                    .padding(-StickerSpec.bleed)
                    .id(ObjectIdentifier(artwork))
                    .transition(.opacity)
            } else {
                Image(uiImage: image).resizable().transition(.opacity)
            }
        }
        .frame(width: size.width, height: size.height)
        .task(id: request) {
            let rendered = await StickerRenderer.shared.sticker(for: image, spec: spec)
            guard !Task.isCancelled else { return }
            withAnimation(splash == nil ? Motion.reduced : splash?.artworkFade) { artwork = rendered }
        }
    }
}

#if DEBUG
private enum StickerSamples {
    static let key: UIImage = {
        let symbol = UIImage(systemName: "key.fill")?
            .withTintColor(UIColor(Theme.accentFill), renderingMode: .alwaysOriginal)
        let size = CGSize(width: 200, height: 200)
        return UIGraphicsImageRenderer(size: size).image { _ in
            symbol?.draw(in: CGRect(origin: .zero, size: size))
        }
    }()
}

#Preview("Sticker image and photo print") {
    VStack(spacing: Theme.Space.l) {
        StickerImage(image: StickerSamples.key).frame(width: 190, height: 190)
        HStack(spacing: Theme.Space.l) {
            StickerImage(image: StickerSamples.key)
            StickerImage(image: StickerSamples.key, isCutout: false)
        }
        .frame(height: 84)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.canvas)
}

#Preview("Sticker view · press, drag and scroll") {
    @Previewable @State var items: [Item] = []
    @Previewable @State var highlights: [UUID: Int] = [:]
    ScrollView {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: Theme.Space.m) {
            ForEach(items) { item in
                Button {
                    highlights[item.id, default: 0] += 1
                } label: {
                    StickerView(item: item)
                        .peelable()
                        .glint(trigger: highlights[item.id])
                        .aspectRatio(1, contentMode: .fit)
                }
                .buttonStyle(PressableStyle(scale: 0.97))
            }
        }
        .padding()
    }
    .background(Theme.canvas)
    .task {
        if let key = StickerSamples.key.cgImage, let file = try? ImageStore.shared.saveSticker(key) {
            items = (0..<30).map { _ in Item(title: "Keys", photoFile: file, stickerFile: file) }
        }
    }
    .onDisappear { ImageStore.shared.delete([items.first?.stickerFile]) }
}
#endif
