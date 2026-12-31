import SwiftUI

/// The things on the app icon, with where each sits in its 1024 artwork (as fractions).
enum IconProp: String, CaseIterable, Identifiable {
    case passport, headphones, sunglasses, receipt

    var id: Self { self }
    var image: Image { Image("Sticker/\(rawValue)") }

    var frame: CGRect {
        switch self {
        case .passport: .icon(0, 0, 490, 506)
        case .headphones: .icon(708, 0, 546, 497)
        case .sunglasses: .icon(0, 811, 600, 443)
        case .receipt: .icon(705, 867, 548, 387)
        }
    }

    /// Each object is cut off by its own corner, so that is where it stays and leaves by.
    var corner: Alignment {
        switch self {
        case .passport: .topLeading
        case .headphones: .topTrailing
        case .sunglasses: .bottomLeading
        case .receipt: .bottomTrailing
        }
    }

    var exit: CGSize {
        CGSize(width: corner.horizontal == .leading ? -1 : 1,
               height: corner.vertical == .top ? -1 : 1)
    }
}

private extension CGRect {
    static func icon(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
        CGRect(x: x / 1254, y: y / 1254, width: width / 1254, height: height / 1254)
    }
}

/// The app icon rebuilt from its parts, so the objects can move and the centre can change.
struct IconArt<Center: View>: View {
    var scatter: CGFloat = 0
    @ViewBuilder var center: Center

    var body: some View {
        GeometryReader { space in
            let side = min(space.size.width, space.size.height)
            let shape = RoundedRectangle(cornerRadius: side * 0.22, style: .continuous)
            ZStack(alignment: .topLeading) {
                Theme.sky
                cloud(.init(x: 0.35, y: 0.115, width: 0.15, height: 0.085), side: side)
                cloud(.init(x: 0.28, y: 0.70, width: 0.25, height: 0.095), side: side)
                ForEach(IconProp.allCases) { prop in
                    place(prop.image, in: prop.frame, side: side)
                        .offset(x: prop.exit.width * scatter * side * 0.45,
                                y: prop.exit.height * scatter * side * 0.45)
                }
                center.frame(width: side, height: side)
            }
            .frame(width: side, height: side, alignment: .topLeading)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Theme.white, lineWidth: 5) }
            .shadow(color: Theme.shadow.opacity(0.2), radius: 12, y: 8)
            .position(x: space.size.width / 2, y: space.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func cloud(_ frame: CGRect, side: CGFloat) -> some View {
        place(Image("Sticker/cloud"), in: frame, side: side)
    }

    private func place(_ image: Image, in frame: CGRect, side: CGFloat) -> some View {
        image
            .resizable()
            .scaledToFit()
            .frame(width: frame.width * side, height: frame.height * side)
            .offset(x: frame.minX * side, y: frame.minY * side)
    }
}

/// One object from the icon on a small patch of sky, for places with nothing to show yet.
struct PropCard: View {
    let prop: IconProp

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At accessibility sizes the words and the button need this room.
        if !typeSize.isAccessibilitySize { card }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.l, style: .continuous)
        return ZStack {
            Theme.sky
            Image("Sticker/cloud")
                .resizable()
                .scaledToFit()
                .frame(width: 62)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: prop.corner.vertical == .top ? .bottomLeading : .topLeading)
                .padding(18)
            prop.image
                .resizable()
                .scaledToFit()
                .frame(width: 128, height: 124, alignment: prop.corner)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: prop.corner)
        }
        .frame(width: 164, height: 150)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Theme.white, lineWidth: 4) }
        .shadow(color: Theme.shadow.opacity(0.16), radius: 8, y: 5)
        .accessibilityHidden(true)
    }
}

/// The page behind home and the welcome: the icon's paper clouds, washed blue.
struct SkyBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { space in
            ZStack {
                Theme.canvas
                cloud(width: 104).position(x: space.size.width * 0.74, y: space.size.height * 0.10)
                cloud(width: 112).position(x: space.size.width * 0.06, y: space.size.height * 0.575)
                cloud(width: 96).position(x: space.size.width * 0.86, y: space.size.height * 0.80)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func cloud(width: CGFloat) -> some View {
        Image("Sticker/cloud")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .colorMultiply(Theme.sky)
            .opacity(colorScheme == .dark ? 0.1 : 0.35)
    }
}

/// "stash." exactly as it is lettered on the icon.
struct Wordmark: View {
    var body: some View {
        Image("Sticker/wordmark")
            .resizable()
            .scaledToFit()
    }
}

#Preview("Icon art") {
    VStack(spacing: Theme.Space.l) {
        IconArt { Wordmark().padding(.horizontal, 8) }
        HStack { PropCard(prop: .receipt); PropCard(prop: .headphones) }
    }
    .padding()
    .background(SkyBackground())
}
