// Run from the repo root with swift scripts/GenerateAppIcon.swift.
import CoreGraphics
import Foundation
import ImageIO

let destination = URL(fileURLWithPath: "Tuck/Assets.xcassets/AppIcon.appiconset")
let theme = try String(contentsOfFile: "Tuck/DesignSystem/Theme.swift", encoding: .utf8)
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func bitmap(sticker: Bool = false) -> CGContext {
    let w = sticker ? 450 : 1024
    let h = sticker ? 558 : 1024
    let alpha: CGImageAlphaInfo = sticker ? .premultipliedLast : .noneSkipLast
    let context = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: space, bitmapInfo: alpha.rawValue)!
    context.translateBy(x: 0, y: CGFloat(h))
    context.scaleBy(x: 1, y: -1)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    return context
}
var canvas = bitmap()

// Share swatches without linking SwiftUI into this script.
func token(_ name: String, dark: Bool = false) -> CGColor {
    let line = theme.split(separator: "\n").first { $0.contains("static let \(name) = Color(") }!
    let hex = line.components(separatedBy: "0x")[dark ? 2 : 1].prefix(6)
    let rgb = Int(hex, radix: 16)!
    let channels = [16, 8, 0].map { CGFloat((rgb >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: channels + [1])!
}

let cobalt = token("cobalt")
let blue = token("cobaltFill", dark: true)
let periwinkle = token("cobalt", dark: true)
let ink = token("ink")
let butter = token("butter")
let paper = token("paper")
let night = token("shadow", dark: true)
let ochre = token("onButter")

extension CGColor {
    func alpha(_ opacity: CGFloat) -> CGColor { copy(alpha: opacity)! }
    func mix(_ other: CGColor, _ amount: CGFloat) -> CGColor {
        let values = zip(components!, other.components!).map { $0 + ($1 - $0) * amount }
        return CGColor(colorSpace: space, components: values)!
    }
    func shift(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
        let c = components!
        let channels = [c[0] * red, c[1] * green, c[2] * blue, c[3]].map { min(1, $0) }
        return CGColor(colorSpace: space, components: channels)!
    }
}
let gold = butter.shift(1, 0.79, 0.21)
let brass = gold.mix(ochre, 0.36)
let cream = paper.mix(butter, 0.12)
let deep = cobalt.mix(ink, 0.49)

func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

func layer(_ x: CGFloat = 0, _ y: CGFloat = 0, angle: CGFloat = 0, _ draw: () -> Void) {
    canvas.saveGState()
    canvas.translateBy(x: x, y: y)
    if angle != 0 { canvas.rotate(by: angle * .pi / 180) }
    draw()
    canvas.restoreGState()
}

func disc(_ radius: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius), transform: nil)
}

func shadow(_ x: CGFloat, _ y: CGFloat, _ blur: CGFloat, _ color: CGColor) {
    canvas.setShadow(offset: CGSize(width: x, height: -y), blur: blur, color: color)
}

func fill(_ path: CGPath, _ color: CGColor) {
    canvas.setFillColor(color)
    canvas.addPath(path)
    canvas.fillPath(using: .evenOdd)
}

func stroke(_ path: CGPath, _ color: CGColor, _ width: CGFloat) {
    canvas.setStrokeColor(color)
    canvas.setLineWidth(width)
    canvas.addPath(path)
    canvas.strokePath()
}

func wash(_ path: CGPath, _ colors: [CGColor], _ a: CGPoint, _ b: CGPoint) {
    layer {
        canvas.addPath(path)
        canvas.clip(using: .evenOdd)
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        canvas.drawLinearGradient(
            gradient, start: a, end: b,
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
}

func save(_ url: URL) {
    // Fine, repeatable grain only on opaque pixels.
    var seed: UInt32 = 129
    let pixels = canvas.data!.assumingMemoryBound(to: UInt8.self)
    for i in stride(from: 0, to: canvas.height * canvas.bytesPerRow, by: 4) {
        guard canvas.alphaInfo == .noneSkipLast || pixels[i + 3] == 255 else { continue }
        seed = 1_664_525 &* seed &+ 1_013_904_223
        let grain = Int(seed >> 29) - 3
        for channel in i..<i + 3 { pixels[channel] = UInt8(clamping: Int(pixels[channel]) + grain) }
    }
    let png = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(png, canvas.makeImage()!, nil)
    guard CGImageDestinationFinalize(png) else { fatalError("Could not write \(url.path)") }
}

func background(_ colors: [CGColor]) {
    let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
    canvas.drawRadialGradient(
        gradient, startCenter: p(104, -32), startRadius: 0,
        endCenter: p(104, -32), endRadius: 1380, options: [.drawsAfterEndLocation])
}

func polygon(_ points: [CGPoint], radii: [CGFloat]) -> CGMutablePath {
    let path = CGMutablePath()
    path.move(to: p((points.last!.x + points[0].x) / 2, (points.last!.y + points[0].y) / 2))
    for (index, point) in points.enumerated() {
        path.addArc(tangent1End: point, tangent2End: points[(index + 1) % points.count], radius: radii[index])
    }
    path.closeSubpath()
    return path
}

func cordShadow(_ path: CGPath, width: CGFloat) {
    layer {
        shadow(9, 21, 30, night.alpha(0.46))
        stroke(path, ink, width)
    }
    layer {
        shadow(4, 7, 8, night.alpha(0.28))
        stroke(path, cream.mix(ochre, 0.52), width)
    }
}

func cord(_ path: CGPath, width: CGFloat) {
    for step in 0..<24 {
        let t = CGFloat(step) / 24
        let f = pow(1 - t, 3)
        layer(-width * 0.12 * t, -width * 0.19 * t) {
            stroke(path, cream.mix(ochre, 0.45 * f).mix(paper, t * 0.84), width * (1 - t * 0.65))
        }
    }
}

func eyelet() {
    layer {
        shadow(2, 5, 6, brass)
        fill(disc(88), brass)
    }
    wash(disc(88), [cream, gold, brass, gold], p(-84, -48), p(83, 42))
    wash(disc(84), [paper, butter, gold, cream], p(-72, -28), p(65, 50))
    wash(disc(74), [butter, brass, butter, cream], p(-54, -52), p(65, 30))
    wash(disc(65), [night, ink, deep], p(-47, -47), p(47, 49))
}

func tag(castShadow: Bool = true) {
    let tag = polygon(
        [p(-269, -187), p(-126, -330), p(126, -330), p(269, -187), p(269, 330), p(-269, 330)],
        radii: [64, 64, 64, 64, 104, 104])
    if castShadow {
        layer(10, 21) {
            shadow(26, 60, 77, night.alpha(0.70))
            fill(tag, brass)
        }
        layer(14, 19) {
            shadow(2, 19, 22, night.alpha(0.42))
            fill(tag, brass)
        }
    }
    // Build the cut edge as slices of the tag beneath its beveled face.
    for i in (0...24).reversed() {
        let z = CGFloat(i)
        layer(z * 0.50, z * 0.76) {
            let shade = pow(z / 25, 3)
            wash(
                tag, [gold, brass, gold.mix(brass, 0.25), brass].map { $0.mix(ochre, shade * 0.26) },
                p(-270, 0), p(270, 32))
        }
    }
    wash(tag, [cream, butter, gold, brass], p(-150, -300), p(171, 314))
    layer {
        canvas.addPath(tag)
        canvas.clip()
        wash(
            tag, [butter.mix(paper, 0.46), butter, butter.shift(1, 0.96, 0.76), gold], p(-164, -252), p(200, 339))
        for i in (1...17).reversed() {
            let t = CGFloat(i) / 17
            layer(-3 * t, -3 * t) { stroke(tag, gold.mix(brass, 0.44).alpha(0.07), CGFloat(i * 2)) }
            layer(8 * t, 4 * t) { stroke(tag, cream.alpha(0.10), CGFloat(i)) }
        }
        layer(2, 2) { stroke(tag, paper.alpha(0.49), 3) }
    }
    layer(0, -198) { eyelet() }
}

func face() {
    let face = CGMutablePath()
    for x in [-100.0, 100.0] {
        face.addRoundedRect(
            in: CGRect(x: x - 24, y: -34, width: 48, height: 94),
            cornerWidth: 24, cornerHeight: 24)
    }
    let smile = CGMutablePath()
    smile.move(to: p(-96, 133))
    smile.addCurve(to: p(96, 133), control1: p(-58, 227), control2: p(58, 227))
    face.addPath(smile.copy(strokingWithWidth: 42, lineCap: .round, lineJoin: .round, miterLimit: 1))
    layer(3, 4) {
        shadow(2, 3, 4, cream)
        fill(face, cream)
    }
    fill(face, ink)
    layer {
        canvas.addPath(face)
        canvas.clip()
        layer(4, 7) { wash(face, [cobalt, deep, cobalt], p(-160, -40), p(154, 180)) }
    }
}

func loop() {
    // The cord casts a shadow until it disappears into the eyelet.
    func path(shortened: Bool) -> CGPath {
        let path = CGMutablePath()
        if shortened {
            path.move(to: p(577, 311))
            path.addLine(to: p(628, 220))
        } else {
            path.move(to: p(535, 470))
            path.addCurve(to: p(628, 220), control1: p(505, 349), control2: p(602, 302))
        }
        path.addCurve(to: p(578, 120), control1: p(587, 196), control2: p(528, 165))
        path.addCurve(to: p(822, 137), control1: p(631, 72), control2: p(781, 83))
        path.addCurve(to: p(711, 231), control1: p(865, 194), control2: p(809, 225))
        if shortened {
            path.addQuadCurve(to: p(598, 324), control: p(641, 257))
        } else {
            path.addCurve(to: p(606, 470), control1: p(687, 228), control2: p(527, 318))
        }
        return path
    }
    cordShadow(path(shortened: true), width: 36)
    layer {
        let clip = CGMutablePath()
        clip.addRect(CGRect(x: 0, y: 0, width: 1024, height: 362))
        clip.addEllipse(in: CGRect(x: 492, y: 317, width: 130, height: 130))
        canvas.addPath(clip)
        canvas.clip()
        cord(path(shortened: false), width: 46)
        wash(clip, [night.alpha(0), night.alpha(0.32)], p(0, 398), p(0, 446))
    }
    layer(648, 241, angle: 26) {
        for i in [0.0, 27.0] {
            let coil = CGMutablePath()
            coil.move(to: p(-39, i))
            coil.addCurve(to: p(39, i + 1), control1: p(-29, i - 9), control2: p(28, i - 11))
            cordShadow(coil, width: 35)
            cord(coil, width: 35)
        }
    }
}

func welcomeSticker() {
    canvas = bitmap(sticker: true)
    layer(220, 268) {
        canvas.scaleBy(x: 0.8, y: 0.8)
        tag(castShadow: false)
        face()
        layer(0, -198) {
            canvas.setBlendMode(.clear)
            fill(disc(65), night)
        }
    }
    save(URL(fileURLWithPath: "Tuck/Features/Welcome/SmilingTag.png"))
}

func icon(_ file: String, backgroundColors: [CGColor], monochrome: Bool = false) {
    canvas = bitmap()
    background(backgroundColors)
    layer(470, 560, angle: 26) {
        tag()
        face()
    }
    loop()
    // Drop blue so the cobalt recesses stay dark against the yellow stock under tint.
    if monochrome {
        let pixels = canvas.data!.assumingMemoryBound(to: UInt8.self)
        for i in stride(from: 0, to: canvas.height * canvas.bytesPerRow, by: 4) {
            let red = Int(pixels[i])
            let green = Int(pixels[i + 1])
            let value = UInt8(clamping: (red + green) / 2 - 10)
            for channel in i..<i + 3 { pixels[channel] = value }
        }
    }
    save(destination.appendingPathComponent(file + ".png"))
}

icon("Tuck", backgroundColors: [periwinkle, blue, cobalt, deep])
icon("TuckDark", backgroundColors: [deep.mix(ink, 0.32), ink, night])
icon("TuckTinted", backgroundColors: [deep, ink, night], monochrome: true)
welcomeSticker()
