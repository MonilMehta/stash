import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

typealias D = CGFloat
typealias V = CGPath
typealias C = CGColor
let space = CGColorSpace(name: CGColorSpace.sRGB)!
var g: CGContext!
let ink = col(0x0e1230), white = col(0xffffff), black = col(0), blue = col(0x2438e0), butter = col(0xffd84d)
func col(_ hex: Int, _ a:D = 1) -> C {
    C(colorSpace:space, components:[D(hex>>16)/255,D(hex>>8 & 255)/255,D(hex & 255)/255,a])!
}
extension CGColor {
    func a(_ opacity:D)->C { self.copy(alpha: opacity)! }
}
func pt(_ x:D, _ y:D) -> CGPoint { CGPoint(x:x,y:y) }
func rect(_ x:D,_ y:D,_ w:D,_ h:D) -> CGRect { CGRect(x:x,y:y,width:w,height:h) }
func box(_ x:D,_ y:D,_ w:D,_ h:D,_ r:D = 0)->V {
    V(roundedRect:rect(x,y,w,h),cornerWidth:r,cornerHeight:r,transform:nil)
}
func dot(_ x:D,_ y:D,_ r:D)->V { V(ellipseIn:rect(x-r,y-r,r*2,r*2),transform:nil) }
func path(_ d:String) -> V {
    let p = CGMutablePath()
    let words = d.split(whereSeparator:{$0 == " " || $0 == "\n"})
    var i=0
    func val() -> D { defer {i+=1}; return D(Double(words[i])!) }
    func point() -> CGPoint { let x=val(); return pt(x,val()) }
    while i<words.count {
        let cmd=words[i]; i+=1
        switch cmd {
        case "M":p.move(to:point())
        case "L":p.addLine(to:point())
        case "C":let a=point(), b=point(); p.addCurve(to:point(),control1:a,control2:b)
        case "Q":let a=point(); p.addQuadCurve(to:point(),control:a)
        case "Z":p.closeSubpath()
        default:fatalError("Bad command \(cmd) in \(d)")
        }
    }
    return p
}
func cut(_ paths:V...) -> V {let p=CGMutablePath();for v in paths {p.addPath(v)};return p}
func state(_ body:()->Void){ g.saveGState(); body(); g.restoreGState() }
func move(_ x:D,_ y:D,_ s:D = 1,_ angle:D = 0,_ body:()->Void) {
    state {
        g.translateBy(x:x,y:y); g.scaleBy(x:s,y:s)
        if angle != 0 { g.rotate(by:angle * .pi/180) }
        body()
    }
}
func tilt(_ x:D,_ y:D,_ angle:D,_ body:()->Void) {
    move(x,y,1,angle){g.translateBy(x:-x,y:-y); body()}
}
func fill(_ v:V, _ c:C) { g.addPath(v); g.setFillColor(c); g.fillPath(using:.evenOdd) }
func f(_ d:String, _ c:C){fill(path(d),c)}
func stroke(_ v:V,_ c:C,_ w:D=1){
    g.addPath(v);g.setLineWidth(w);g.setStrokeColor(c);g.strokePath()
}
func l(_ d:String, _ c:C,_ w:D=1){stroke(path(d),c,w)}
func clip(_ v:V,_ body:()->Void) {state{g.addPath(v);g.clip(using:.evenOdd);body()}}
func grad(_ v:V,_ colors:[C],_ x:D,_ y:D,_ xx:D,_ yy:D,_ stops:[D]?=nil) {
    clip(v){
        let gr=CGGradient(colorsSpace:space,colors:colors as CFArray,locations:stops)!
        g.drawLinearGradient(gr,start:pt(x,y),end:pt(xx,yy),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
}
func glow(_ v:V,_ colors:[C],_ x:D,_ y:D,_ r:D) {
    clip(v) {
        let gr=CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil)!
        g.drawRadialGradient(gr,startCenter:pt(x,y),startRadius:0,endCenter:pt(x,y),endRadius:r,options:[.drawsAfterEndLocation])
    }
}
func shade(_ c:C,_ blur:D,_ x:D=0,_ y:D=0,_ body:()->Void) {
    state{
        let t=g.ctm, s=hypot(t.a,t.b)
        g.setShadow(offset:CGSize(width:x*s,height:-y*s),blur:blur*s,color:c)
        body()
    }
}
func paint(_ w:D, _ h:D, _ scale:D=1, _ body:()->Void) -> CGImage {
    let old=g
    let ww=Int((w*scale).rounded()), hh=Int((h*scale).rounded())
    g=CGContext(data:nil,width:ww,height:hh,bitsPerComponent:8,bytesPerRow:4*ww,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
    g.translateBy(x:0,y:D(hh));g.scaleBy(x:scale,y:-scale)
    g.setLineCap(.round);g.setLineJoin(.round);g.interpolationQuality = .high
    body()
    let im=g.makeImage()!
    g=old
    return im
}
func save(_ name:String, _ im:CGImage) {
    let u=URL(fileURLWithPath:name+".png")
    let out=CGImageDestinationCreateWithURL(u as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(out,im,nil);precondition(CGImageDestinationFinalize(out))
    print(name, im.width,im.height)
}
func load(_ filename:String) -> CGImage {
    let src=CGImageSourceCreateWithURL(URL(fileURLWithPath:filename) as CFURL,nil)!
    return CGImageSourceCreateImageAtIndex(src,0,nil)!
}
func image(_ im:CGImage,_ x:D,_ y:D,_ w:D,_ h:D) {
    move(x,y+h) { g.scaleBy(x:1,y:-1);g.draw(im,in:rect(0,0,w,h)) }
}
enum Align { case left, mid, right }
@discardableResult
func text(_ s:String,_ x:D,_ y:D,_ size:D, _ c:C, _ wt:NSFont.Weight = .regular, _ align:Align = .left,_ kern:D=0,_ mono:Bool=false)->D {
    let font = mono ? NSFont.monospacedSystemFont(ofSize:size,weight:wt) : NSFont.systemFont(ofSize:size,weight:wt)
    let str=NSAttributedString(string:s,attributes:[.font:font,.foregroundColor:NSColor(cgColor:c)!, .kern:kern])
    let line=CTLineCreateWithAttributedString(str), width=D(CTLineGetTypographicBounds(line,nil,nil,nil))
    let offset:D = align == .left ? 0 : (align == .mid ? width/2 : width)
    move(x-offset,y+(font.ascender+font.descender)/2) {
        g.scaleBy(x:1,y:-1);g.textMatrix = .identity;g.textPosition = .zero
        CTLineDraw(line,g)
    }
    return width
}
let sq=box(0,0,100,100)
// Continuous corners, for display only. None of the masters use this path.
func squircle(_ x:D,_ y:D,_ side:D)->V {
    let p=CGMutablePath()
    p.move(to:pt(50,0))
    for i in 0..<4 {
        func q(_ a:D,_ b:D)->CGPoint {
            switch i {
            case 0:return pt(a,b)
            case 1:return pt(100-b,a)
            case 2:return pt(100-a,100-b)
            default:return pt(b,100-a)
            }
        }
        p.addLine(to:q(64,0))
        p.addCurve(to:q(92.7,7.3),control1:q(78,0),control2:q(86.3,0.9))
        p.addCurve(to:q(100,36),control1:q(99.1,13.7),control2:q(100,22))
        p.addLine(to:q(100,50))
    }
    p.closeSubpath()
    var t=CGAffineTransform(translationX:x,y:y).scaledBy(x:side/100,y:side/100)
    return p.copy(using:&t)!
}
func masked(_ im:CGImage,_ x:D,_ y:D,_ w:D, _ edge:Bool=true) {
    let mask=squircle(x,y,w)
    shade(ink.a(0.15),w*0.075,0,w*0.04){fill(mask,ink.a(0.9))}
    clip(mask) {
        image(im,x,y,w,w)
        if edge {
            let outline=mask.copy(strokingWithWidth:w*0.016,lineCap:.round,lineJoin:.round,miterLimit:1)
            grad(outline,[white.a(0.36),white.a(0.12),white.a(0.18)],x+w*0.38,y,x+w*0.56,y+w)
        }
    }
}
