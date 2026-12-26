import Combine
import ImageIO
import SwiftUI

struct DetailHero: View {
    let item: Item
    @StateObject private var artwork: DetailArtwork
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var showingPhoto = false
    @State private var fullScreen = false
    @Namespace private var photoZoom

    init(item: Item) {
        self.item = item
        _artwork = StateObject(wrappedValue: DetailArtwork(photo: item.photoFile, sticker: item.stickerFile))
    }

    var body: some View {
        Group {
            if let photo = artwork.photo {
                header(photo)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            ShareLink(item: ImageStore.shared.url(for: item.photoFile),
                                      preview: SharePreview(item.title, image: Image(uiImage: photo))) {
                                Label("Share photo", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
            } else {
                VStack(spacing: Theme.Space.s) {
                    if let sticker = artwork.sticker {
                        StickerImage(image: sticker).frame(height: 160)
                    }
                    Text("Photo unavailable").font(.display(.headline))
                    Text("Take another photo to save a new copy.").foregroundStyle(Theme.inkSoft)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(Theme.Space.m)
            }
        }
        .task { await artwork.refine() }
    }

    private func header(_ photo: UIImage) -> some View {
        GeometryReader { proxy in
            GlassEffectContainer {
                ZStack(alignment: .bottomLeading) {
                    Button {
                        fullScreen = true
                    } label: {
                        scene(photo, size: proxy.size)
                            .matchedTransitionSource(id: item.id, in: photoZoom)
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                    .foregroundStyle(Theme.cobalt)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .glassEffect(.regular.interactive(), in: .circle)
                                    .padding(Theme.Space.m)
                            }
                            .contentShape(.rect)
                    }
                    .buttonStyle(PressableStyle(scale: 0.985))
                    .accessibilityLabel("View full photo of \(item.title)")
                    .fullScreenCover(isPresented: $fullScreen) {
                        let viewer = DetailPhotoViewer(file: item.photoFile, title: item.title, preview: photo)
                        if reduced {
                            viewer
                        } else {
                            viewer.navigationTransition(.zoom(sourceID: item.id, in: photoZoom))
                        }
                    }

                    if let sticker = artwork.sticker {
                        Button {
                            withAnimation(reduced ? Motion.reduced : Motion.snappy) {
                                showingPhoto.toggle()
                            }
                        } label: {
                            Group {
                                if showingPhoto {
                                    Image(uiImage: sticker).resizable().scaledToFit().padding(7)
                                } else {
                                    Image(systemName: "photo")
                                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                        .foregroundStyle(Theme.cobalt)
                                }
                            }
                            .frame(width: 44, height: 44)
                            .contentShape(.circle)
                        }
                        .buttonStyle(PressableStyle())
                        .glassEffect(.regular.interactive(), in: .circle)
                        .accessibilityLabel(showingPhoto ? "Show sticker" : "Show original photo")
                        .padding(Theme.Space.m)
                    }
                }
            }
        }
        .aspectRatio(1.12, contentMode: .fit)
    }

    private func scene(_ photo: UIImage, size: CGSize) -> some View {
        let lifted = artwork.sticker != nil && !showingPhoto
        let still = reduced
        let height = size.height * (lifted && !still ? 0.82 : 1)
        return ZStack(alignment: .top) {
            ZStack {
                if lifted {
                    Image(uiImage: photo)
                        .resizable().scaledToFill()
                        .frame(width: size.width, height: height)
                        .blur(radius: 4)
                        .overlay {
                            LinearGradient(colors: [Theme.canvas.opacity(0.60), Theme.canvas.opacity(0.95)],
                                           startPoint: .top, endPoint: .bottom)
                        }
                        .transition(.opacity)
                } else {
                    Image(uiImage: photo)
                        .resizable().scaledToFit()
                        .frame(width: size.width, height: height)
                        .background(Theme.sunken)
                        .transition(.opacity)
                }
            }
            .visualEffect { effect, geometry in
                // Keep the photo's lower edge above the title as the image drifts.
                let y = still ? 0 : geometry.frame(in: .scrollView(axis: .vertical)).minY
                return effect.offset(y: min(max(0, -y) * 0.20, geometry.size.height * 0.20))
            }
            .frame(width: size.width, height: height)
            .clipShape(.rect(bottomLeadingRadius: Theme.Radius.l, bottomTrailingRadius: Theme.Radius.l))
            .visualEffect { effect, geometry in
                let y = still ? 0 : geometry.frame(in: .scrollView(axis: .vertical)).minY
                let stretch = max(0, y) / max(1, geometry.size.height)
                return effect.scaleEffect(1 + stretch, anchor: .bottom)
            }

            if lifted, let sticker = artwork.sticker {
                StickerImage(image: sticker)
                    .frame(width: size.width * 0.66, height: size.height * 0.72)
                    .rotationEffect(item.stickerTilt)
                    .offset(y: size.height * 0.24)
                    .transition(still ? .opacity : .scale(scale: 0.78, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
    }
}

// The zoom destination needs an image on its very first pass. StateObject's
// autoclosure reads a small subsampled image only once per mounted item.
private final class DetailArtwork: ObservableObject {
    private let photoFile: String
    private let stickerFile: String?
    @Published private(set) var photo: UIImage?
    @Published private(set) var sticker: UIImage?

    init(photo: String, sticker: String?) {
        photoFile = photo
        stickerFile = sticker
        self.photo = Self.read(photo, preview: true)
        self.sticker = sticker.flatMap { Self.read($0, preview: true) }
    }

    func refine() async {
        let images = ImageStore.shared
        async let photoImage = images.thumbnail(photoFile, maxPixel: 1200)
        if let stickerFile, let sharper = await images.thumbnail(stickerFile, maxPixel: 800), !Task.isCancelled {
            sticker = sharper
        }
        if let sharper = await photoImage, !Task.isCancelled { photo = sharper }
    }

    // A zoomed photo should be released on dismissal instead of retained in
    // ImageStore's thumbnail cache.
    @concurrent
    static func fullPhoto(_ file: String) async -> UIImage? {
        read(file, preview: false)
    }

    private nonisolated static func read(_ file: String, preview: Bool) -> UIImage? {
        let url = ImageStore.shared.url(for: file)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        var options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: preview ? 240 : 4096
        ]
        if preview {
            options[kCGImageSourceCreateThumbnailFromImageIfAbsent] = true
            options[kCGImageSourceSubsampleFactor] = 8
        } else {
            options[kCGImageSourceCreateThumbnailFromImageAlways] = true
        }
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}

private struct DetailPhotoViewer: View {
    let file: String
    let title: String
    let preview: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var photo: UIImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Theme.canvas.ignoresSafeArea()
            DetailZoomPhoto(image: photo ?? preview, title: title)
                .ignoresSafeArea()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close photo")
            .padding(Theme.Space.m)
        }
        .task {
            if let result = await DetailArtwork.fullPhoto(file), !Task.isCancelled { photo = result }
        }
    }
}

// Let UIScrollView own pinch, pan, deceleration and rubber-banding. Refining
// the image doesn't reset a pinch that started during presentation.
private struct DetailZoomPhoto: UIViewRepresentable {
    let image: UIImage
    let title: String
    @Environment(\.accessibilityReduceMotion) private var reduced

    func makeUIView(context: Context) -> PhotoScrollView {
        PhotoScrollView()
    }

    func updateUIView(_ view: PhotoScrollView, context: Context) {
        view.photo.image = image
        view.accessibilityLabel = title
        view.reduced = reduced
        view.setNeedsLayout()
    }

    final class PhotoScrollView: UIScrollView, UIScrollViewDelegate {
        let photo = UIImageView()
        var reduced = false
        private var viewport = CGSize.zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            delegate = self
            showsVerticalScrollIndicator = false
            showsHorizontalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            maximumZoomScale = 6
            photo.contentMode = .scaleAspectFit
            addSubview(photo)
            let tap = UITapGestureRecognizer(target: self, action: #selector(doubleTap))
            tap.numberOfTapsRequired = 2
            addGestureRecognizer(tap)
            isAccessibilityElement = true
            accessibilityTraits = [.image, .adjustable]
        }

        required init?(coder: NSCoder) { nil }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.size != viewport, !bounds.isEmpty, let image = photo.image else { return }
            viewport = bounds.size
            zoomScale = 1
            let scale = min(viewport.width / image.size.width, viewport.height / image.size.height)
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            photo.frame = CGRect(origin: .zero, size: size)
            contentSize = size
            scrollViewDidZoom(self)
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            photo.center = CGPoint(x: max(bounds.width, contentSize.width) / 2,
                                   y: max(bounds.height, contentSize.height) / 2)
        }

        @objc private func doubleTap(_ gesture: UITapGestureRecognizer) {
            if zoomScale > 1 {
                setZoomScale(1, animated: !reduced)
            } else {
                let center = gesture.location(in: photo)
                let width = bounds.width / 3, height = bounds.height / 3
                zoom(to: CGRect(x: center.x - width / 2, y: center.y - height / 2,
                                width: width, height: height), animated: !reduced)
            }
        }

        override func accessibilityIncrement() { setZoomScale(min(zoomScale + 1, maximumZoomScale), animated: !reduced) }
        override func accessibilityDecrement() { setZoomScale(max(zoomScale - 1, minimumZoomScale), animated: !reduced) }
    }
}
