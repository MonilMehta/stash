// Run from the project root on macOS with swift scripts/GenerateAppIcon.swift.
import CoreGraphics
import Foundation
import ImageIO

let destination = URL(fileURLWithPath: "Tuck/Assets.xcassets/AppIcon.appiconset/Tuck.png")
let theme = try String(contentsOfFile: "Tuck/DesignSystem/Theme.swift", encoding: .utf8)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let canvas = CGContext(
    data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!
canvas.translateBy(x: 0, y: 1024)
canvas.scaleBy(x: 1, y: -1)

// Use the same swatches as the app without linking SwiftUI into this script.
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
let paper = token("surface")

func blend(_ a: CGColor, _ b: CGColor, _ amount: CGFloat) -> CGColor {
    let components = zip(a.components!, b.components!).map { $0 + ($1 - $0) * amount }
    return CGColor(colorSpace: space, components: components)!
}

func wash(_ colors: [CGColor], from start: CGPoint, to end: CGPoint) {
    let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
    canvas.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func layer(_ draw: () -> Void) {
    canvas.saveGState()
    draw()
    canvas.restoreGState()
}

func shadow(_ y: CGFloat, blur: CGFloat, opacity: CGFloat) {
    canvas.setShadow(offset: CGSize(width: 0, height: -y), blur: blur, color: ink.copy(alpha: opacity))
}

wash([blend(blue, periwinkle, 0.45), cobalt, blend(cobalt, ink, 0.6)],
     from: .zero, to: CGPoint(x: 185, y: 660))

// Clipped shoulders, a real aperture, and a thin cut edge on the stock.
layer {
    canvas.translateBy(x: 534, y: 435)
    canvas.rotate(by: 16 * .pi / 180)
    canvas.scaleBy(x: 1.11, y: 1.11)
    let tag = CGMutablePath()
    tag.move(to: CGPoint(x: -268, y: 500))
    tag.addArc(tangent1End: CGPoint(x: -268, y: -133), tangent2End: CGPoint(x: -138, y: -263), radius: 55)
    tag.addArc(tangent1End: CGPoint(x: -138, y: -263), tangent2End: CGPoint(x: 138, y: -263), radius: 55)
    tag.addArc(tangent1End: CGPoint(x: 138, y: -263), tangent2End: CGPoint(x: 268, y: -133), radius: 55)
    tag.addArc(tangent1End: CGPoint(x: 268, y: -133), tangent2End: CGPoint(x: 268, y: 500), radius: 55)
    tag.addLine(to: CGPoint(x: 268, y: 500))
    tag.closeSubpath()
    tag.addEllipse(in: CGRect(x: -58, y: -181, width: 116, height: 116))

    layer {
        canvas.translateBy(x: 0, y: 10)
        shadow(24, blur: 44, opacity: 0.46)
        canvas.addPath(tag)
        canvas.setFillColor(blend(butter, token("onButter"), 0.23))
        canvas.fillPath(using: .evenOdd)
    }
    canvas.addPath(tag)
    canvas.clip(using: .evenOdd)
    wash([blend(butter, paper, 0.38), butter, butter],
         from: CGPoint(x: -200, y: -263), to: CGPoint(x: 240, y: 250))
    canvas.addPath(tag)
    canvas.setStrokeColor(paper.copy(alpha: 0.44)!)
    canvas.setLineWidth(9)
    canvas.strokePath()
}

// Dip the lip through the middle to show the tag sliding into the pocket.
let pocket = CGMutablePath()
pocket.move(to: CGPoint(x: -90, y: 445))
pocket.addQuadCurve(to: CGPoint(x: 1114, y: 445), control: CGPoint(x: 512, y: 915))
pocket.addLine(to: CGPoint(x: 1114, y: 1100))
pocket.addLine(to: CGPoint(x: -90, y: 1100))
pocket.closeSubpath()
for (offset, blur, opacity) in [(-10.0, 60.0, 0.42), (-3.0, 12.0, 0.23)] {
    layer {
        shadow(offset, blur: blur, opacity: opacity)
        canvas.addPath(pocket)
        canvas.setFillColor(cobalt)
        canvas.fillPath()
    }
}

canvas.addPath(pocket)
canvas.clip()
wash([blend(blue, periwinkle, 0.65), blue, cobalt, blend(cobalt, ink, 0.3)],
     from: CGPoint(x: 436, y: 525), to: CGPoint(x: 528, y: 1100))
canvas.addPath(pocket)
canvas.setLineWidth(12)
canvas.setStrokeColor(paper.copy(alpha: 0.45)!)
canvas.strokePath()

canvas.translateBy(x: 0, y: 66)
canvas.setLineCap(.round)
canvas.setLineWidth(12)
canvas.setLineDash(phase: -15, lengths: [40, 38])
canvas.addPath(pocket)
canvas.setStrokeColor(paper.copy(alpha: 0.44)!)
shadow(3, blur: 4, opacity: 0.5)
canvas.strokePath()

let png = CGImageDestinationCreateWithURL(destination as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(png, canvas.makeImage()!, nil)
guard CGImageDestinationFinalize(png) else { fatalError("Could not write \(destination.path)") }
