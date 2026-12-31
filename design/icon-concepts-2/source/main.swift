// Tuck icon studies. In design/icon-concepts-2 run sh source/draw.sh
// To export just the transparent item artwork run sh source/draw.sh --companions.
// This is a self-contained, offline macOS drawing file. Units are 1/1024 of an icon.
import AppKit
import CoreText
import ImageIO

typealias G = CGFloat
typealias Path = CGPath
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let white = 0xFFFFFF
let ink = 0x141420
func point(_ x:G,_ y:G) -> CGPoint { CGPoint(x:x,y:y) }
func rect(_ x:G,_ y:G,_ w:G,_ h:G) -> CGRect { CGRect(x:x,y:y,width:w,height:h) }
func color(_ hex:Int,_ a:G=1) -> CGColor {
    CGColor(colorSpace:space,components:[G(hex >> 16 & 255)/255,G(hex >> 8 & 255)/255,G(hex & 255)/255,a])!
}
func box(_ x:G,_ y:G,_ w:G,_ h:G,_ r:G=0) -> Path {
    CGPath(roundedRect:rect(x,y,w,h),cornerWidth:r,cornerHeight:r,transform:nil)
}
func oval(_ x:G,_ y:G,_ rx:G,_ ry:G?=nil) -> Path {
    let v = ry ?? rx
    return CGPath(ellipseIn:rect(x-rx,y-v,rx*2,v*2),transform:nil)
}
// Absolute SVG path data. Every command is explicit.
func path(_ spec:String) -> Path {
    let p = CGMutablePath()
    var tokens = spec.split(whereSeparator: { $0.isWhitespace || $0 == "," }).makeIterator()
    func next() -> CGPoint { point(G(Double(tokens.next()!)!),G(Double(tokens.next()!)!)) }
    while let op = tokens.next() {
        switch op {
        case "M": p.move(to:next())
        case "L": p.addLine(to:next())
        case "C": let a=next(), b=next(); p.addCurve(to:next(),control1:a,control2:b)
        case "Q": let a=next(); p.addQuadCurve(to:next(),control:a)
        case "Z": p.closeSubpath()
        default: fatalError("Unknown path instruction \(op)")
        }
    }
    return p
}
func canvas(_ w:Int,_ h:Int,_ alpha:Bool=false) -> CGContext {
    let a:CGImageAlphaInfo = alpha ? .premultipliedLast : .noneSkipLast
    let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,bitmapInfo:a.rawValue)!
    c.translateBy(x:0,y:G(h)); c.scaleBy(x:1,y:-1)
    c.setLineCap(.round); c.setLineJoin(.round); c.interpolationQuality = .high
    return c
}
var c=canvas(1,1)
func group(_ draw:()->Void) { c.saveGState(); draw(); c.restoreGState() }
func within(_ shape:Path, _ draw:()->Void) { group { c.addPath(shape); c.clip(using:.evenOdd); draw() } }
func at(_ x:G,_ y:G,_ scale:G=1,_ degrees:G=0,_ draw:()->Void) {
    group {
        c.translateBy(x:x,y:y)
        c.rotate(by:degrees * .pi/180); c.scaleBy(x:scale,y:scale)
        draw()
    }
}
func fill(_ shape:Path,_ rgb:Int,_ a:G=1) {
    c.setFillColor(color(rgb,a)); c.addPath(shape); c.fillPath(using:.evenOdd)
}
func stroke(_ shape:Path,_ rgb:Int,_ width:G,_ a:G=1) {
    c.addPath(shape); c.setStrokeColor(color(rgb,a)); c.setLineWidth(width); c.strokePath()
}
func shadow(_ blur:G, _ dy:G, _ rgb:Int, _ opacity:G, _ draw:()->Void) {
    group { c.setShadow(offset:CGSize(width:0,height:-dy),blur:blur,color:color(rgb,opacity)); draw() }
}
func image(_ img:CGImage,_ x:G,_ y:G,_ w:G,_ h:G?=nil) {
    let hh = h ?? w
    group {
        c.translateBy(x:x,y:y+hh); c.scaleBy(x:1,y:-1)
        c.draw(img,in:rect(0,0,w,hh))
    }
}
func save(_ name:String,_ img:CGImage) {
    let url=URL(fileURLWithPath:name+".png")
    let file=CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(file,img,nil); precondition(CGImageDestinationFinalize(file))
}
func gradient(_ colors:[CGColor],_ stops:[G]?=nil) -> CGGradient {
    CGGradient(colorsSpace:space,colors:colors as CFArray,locations:stops)!
}
let square = box(0,0,1024,1024)
func linear(_ shape:Path,_ colors:[Int],_ x:G,_ y:G,_ x2:G,_ y2:G,_ stops:[G]?=nil) {
    within(shape) {
        c.drawLinearGradient(gradient(colors.map{color($0)},stops),start:point(x,y),end:point(x2,y2),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
}
// Elliptical fields with an eased falloff for blends of three or more hues.
func light(_ rgb:Int,_ alpha:G,_ x:G,_ y:G,_ radius:G,_ ry:G?=nil,_ angle:G=0) {
    at(x,y,1,angle) {
        c.scaleBy(x:radius,y:ry ?? radius)
        let vals:[G] = [1,0.94,0.75,0.46,0.20,0.045,0]
        let g=gradient(vals.map{color(rgb,$0*alpha)})
        c.drawRadialGradient(g,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:1,options:[])
    }
}
func edge(_ shape:Path,_ w:G=6,_ strength:G=0.65) {
    within(shape) {
        let edge=shape.copy(strokingWithWidth:w,lineCap:.round,lineJoin:.round,miterLimit:2)
        within(edge) {
            let cols:[G] = [1,0.1,0.02,0.85,0,0.4]
            c.drawLinearGradient(gradient(cols.map{color(white,$0*strength)}),start:point(230,175),
                                 end:point(820,790),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
    }
}
func paint(_ shape:Path,_ shades:[Int],_ x:G,_ y:G,_ xx:G,_ yy:G,_ stops:[G]?=nil,_ washes:()->Void) {
    linear(shape,shades,x,y,xx,yy,stops)
    within(shape,washes)
}
struct Noise {
    var seed:UInt32=21362083
    mutating func unit() -> G {
        seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
        return G(seed & 0x00ffffff)/16777216
    }
}
// Ink flecks, scattered on a jittered grid. The denser flecks follow patches
// of colour. Do this before the eyes so their shapes remain a clean knockout.
func stipple(_ form:Path,_ seed:UInt32) {
    var r = Noise(seed:seed)
    within(form) {
        for y in stride(from:110,through:920,by:7) {
            for x in stride(from:90,through:940,by:7) {
                let xx=G(x)+r.unit()*10, yy=G(y)+r.unit()*10
                let u=(xx-512)/366,v=(yy-510)/340
                let f=min(1,0.1+0.65*(u*u+v*v)+0.18*cos(xx/55+yy/92))
                if r.unit() < f*0.72 {
                    let rad=0.65+pow(r.unit(),2)*2.6
                    let bright=r.unit() > 0.23
                    fill(oval(xx,yy,rad),bright ? 0xfff6ec : 0x1c073b, (bright ? 0.31:0.14)*(0.16+0.84*r.unit()))
                }
            }
        }
    }
}
func grain(_ amount:G) {
    var r = Noise()
    let pixels=c.data!.assumingMemoryBound(to:UInt8.self)
    for i in stride(from:0,to:c.height*c.bytesPerRow,by:4) where pixels[i+3] == 255 {
        let v=Int(((r.unit()+r.unit()+r.unit())-1.5)*amount)
        for j in i..<i+3 { pixels[j]=UInt8(clamping:Int(pixels[j])+v) }
    }
}
func eyes(_ x:G,_ y:G,_ space:G,_ w:G,_ h:G,_ angle:G=0,_ type:Int=0) {
    at(x,y,1,angle) {
        for dir:G in [-1,1] {
            at(dir*space/2,0) {
                switch type {
                case 1,2:
                    let p=CGMutablePath(), sign:G = type==1 ? 1 : -1
                    p.move(to:point(-w/2,sign*h*0.30))
                    p.addCurve(to:point(w/2,sign*h*0.30),control1:point(-w*0.34,-sign*h*0.53),control2:point(w*0.34,-sign*h*0.53))
                    stroke(p,white,w*0.43)
                case 3:
                    let a=w * (dir>0 ? 0.88:1), b=h * (dir>0 ? 0.65:1)
                    fill(box(-a/2,-b/2,a,b,a/2),white)
                default: fill(box(-w/2,-h/2,w,h,w/2),white)
                }
            }
        }
    }
}

// Each ink set goes from a bright rim through the body to the darkest crease.
let tangerine = [0xFFEA79,0xFFAF18,0xFF6315,0xFA3437,0xF00F5B,0xBB074C,0xA40741]
let iris = [0x98FCFF,0x65B7FF,0x545AFF,0x6634F6,0x8726EB,0x4C17C6,0x281597]
let lagoon = [0xD8FF8A,0x56FCCC,0x08D998,0x00AD85,0x008B84,0x03668C,0x064278]
let rose = [0xFFDDC2,0xFF97BB,0xFF539E,0xFF266C,0xE20679,0xBC136F,0x8D095D]
let sky = [0xAEFCFF,0x54DDFF,0x1797FF,0x145BFA,0x2943EB,0x1D23C6,0x101794]
let honey = [0xFFF388,0xFFDB1D,0xFFAA00,0xFF7800,0xFA510F,0xD73907,0xBD2401]

// A · Pip. A round body flows into one upturned arm, like a blanket
// pulled up to the nose. The hollow between the two arcs stays open.
func pip(_ a:[Int],_ expression:Int=0) {
    let body = path("""
    M 137 499 C 137 308 258 165 441 165
    C 552 165 631 224 676 320 C 688 346 704 349 728 337
    C 810 297 889 361 889 477
    C 889 703 740 856 510 856 C 294 856 137 714 137 499 Z
    """)
    let curl = path("""
    M 137 499 C 153 565 223 603 319 603
    C 491 603 582 507 645 413 C 669 377 695 348 728 337
    C 810 297 889 361 889 477
    C 889 703 740 856 510 856 C 294 856 137 714 137 499 Z
    """)
    paint(body,[a[1],a[2],a[3],a[5]],259,185,525,636) {
        light(a[0],1.00,143,345,280,425,23)
        light(a[2],1,401,390,256)
        light(a[4],0.86,695,302,254)
        light(a[6],0.86,490,619,330,108,-28)
        light(a[5],0.82,619,433,173,93,-53)
        light(a[1],0.68,500,116,303,122,14)
    }
    paint(curl,[a[0],a[1],a[2],a[3],a[4]],861,409,363,819,[0,0.21,0.54,0.8,1]) {
        light(a[4],0.95,251,640,286,198,29)
        light(a[1],0.72,544,552,310,102,-32)
        light(a[0],0.65,738,329,205,86,-34)
        light(a[3],0.62,823,743,320)
        light(a[1],0.55,464,903,277,122,1)
    }
    edge(curl,4,0.38)
    stipple(body,78642)
    grain(29)
    eyes(430,429,147,78,104,-6,expression)
}
// B · Kip. The sides of the pouch fold across each other below the eyes.
func kip(_ a:[Int],_ expression:Int=1) {
    let body=path("""
    M 212 691 C 184 593 185 466 166 334
    C 151 226 202 159 284 159
    C 397 159 421 306 515 306
    C 608 306 644 182 746 198
    C 840 212 875 288 841 400
    C 805 522 822 653 761 748
    C 713 823 620 857 481 850
    C 341 843 241 792 212 691 Z
    """)
    let left=path("""
    M 166 334 C 184 454 357 500 503 627 C 586 697 636 778 637 832
    C 581 879 334 887 189 760 L 138 362 Z
    """)
    let right=path("""
    M 841 400 C 803 518 639 512 512 616
    C 423 689 400 766 417 863
    L 794 899 L 880 428 Z
    """)
    at(535,508,1,-8) {
        at(-513,-508) {
            paint(body,[a[1],a[2],a[3],a[6]],509,215,491,676) {
                light(a[0],0.96,181,211,202,375,-15)
                light(0xFFAFED,0.83,801,151,315,293)
                light(a[4],0.95,712,518,319)
                light(a[6],0.76,389,581,331,85,32)
                light(a[6],0.78,675,558,276,77,-25)
                paint(left,[a[1],a[2],a[4]],188,463,481,845) {
                    light(a[0],0.9,147,432,178,320,-9)
                    light(a[6],0.85,490,722,115,265,29)
                }
                paint(right,[0xFFADEE,a[4],a[3],a[2]],773,473,579,864) {
                    light(0xFEB2FF,0.76,861,526,210)
                    light(a[1],0.8,489,853,258)
                }
                edge(right,4,0.28)
            }
            stipple(body,53221)
            grain(30)
            if expression == 1 { eyes(524,464,145,75,53,5,1) }
            else { eyes(530,466,133,68,94,5,expression) }
        }
    }
}
// C · Pea. A small light held between two scooped paws.
func pea(_ a:[Int],_ expression:Int=3) {
    let body=path("""
    M 510 143 C 658 143 733 237 779 379
    C 809 470 898 501 898 632
    C 898 752 800 846 667 846
    C 593 846 558 794 558 747
    L 466 747 C 466 794 431 846 357 846
    C 224 846 126 752 126 632
    C 126 501 215 470 245 379
    C 291 237 362 143 510 143 Z
    """)
    paint(body,[a[1],a[2],a[3],a[5]],361,153,609,684) {
        light(a[0],0.88,278,237,294,315)
        light(a[3],1,455,387,258)
        light(a[1],0.86,704,262,215)
        light(a[6],0.85,525,656,366,251)
    }
    let pearl=oval(512,665,174)
    paint(pearl,[0xFFFCD9,0xFFDD61,0xFFA51C],502,516,534,794) {
        light(white,0.8,453,535,110)
        light(0xFF7D0E,0.55,651,737,152)
    }
    for side:G in [-1,1] {
        at(512,0) {
            c.scaleBy(x:side,y:1); c.translateBy(x:-512,y:0)
            let arm=path("""
            M 794 418 C 832 482 898 519 898 632 C 898 752 800 846 667 846
            C 593 846 558 794 558 747 C 558 694 588 659 651 631
            C 744 590 812 542 794 418 Z
            """)
            paint(arm,[a[0],a[1],a[2],a[4]],685,601,803,834) {
                light(a[1],0.70,606,702,135)
                light(a[3],1,824,463,243)
                light(a[2],0.8,896,536,161)
                light(a[5],0.46,548,849,235)
            }
        }
    }
    stipple(body,33674)
    grain(28)
    eyes(499,360,141,74,106,8,expression)
}
func character(_ id:String, _ custom:[Int]?=nil,_ expression:Int?=nil) -> CGImage {
    let old=c; c=canvas(1024,1024,true)
    if id == "A" { pip(custom ?? tangerine,expression ?? 0) }
    else if id == "B" { kip(custom ?? iris,expression ?? 1) }
    else { pea(custom ?? lagoon,expression ?? 3) }
    let img=c.makeImage()!; c=old
    return img
}
func field(_ id:String,_ style:Int) {
    if style==1 { linear(square,[0x303036,0x141415],512,0,512,1024) }
    else if style==2 { linear(square,[0x342941,0x18121E],512,0,512,1024) }
    else { linear(square, [white,0xF8F7FA],512,0,512,1024) }
}
func icon(_ id:String,_ style:Int=0) -> CGImage {
    let old=c; c=canvas(1024,1024)
    if ["A","B","C"].contains(id) {
        field(id,style)
        let alternate:[[Int]?] = [nil,nil,[0xFFFAFF,0xEDCEFF,0xB681E5,0xA46CDB,0x9453C6,0x79339F,0x451C62],iris,lagoon,rose]
        let mark=character(id,alternate[style])
        image(mark,0,0,1024)
    } else { glyph(id,style) }
    let img=c.makeImage()!; c=old
    return img
}

// D · Pleat. Two corners of a single folded sheet slip past one another.
func pleat() {
    linear(square,[0x6C88FF,0x3341FF,0x1D0DC4],570,0,410,1024)
    light(0x14CDFF,0.76,912,72,772)
    light(0x7500FF,0.74,0,781,823)
    light(0x1B1FB4,0.67,598,774,433,390)
    let back=path("""
    M 161 376 Q 161 306 215 276 L 396 171
    Q 448 141 498 184 L 822 462
    Q 863 496 863 552 Q 863 601 812 635
    L 563 811 Q 512 847 461 811
    L 211 634 Q 161 599 161 536 Z
    """)
    let wing=path("""
    M 161 376 Q 161 306 215 276 L 396 171
    Q 448 141 498 184 L 751 401
    L 485 612 L 235 403 Q 163 343 161 421 Z
    """)
    let front=path("""
    M 161 523 C 166 566 206 583 253 549 L 747 208
    C 806 167 863 200 863 268 L 863 552
    Q 863 601 812 635 L 563 811
    Q 512 847 461 811 L 211 634 Q 161 599 161 536 Z
    """)
    light(0x74CBFF,0.43,363,319,420,324)
    light(0xFFA6FF,0.4,510,813,360,135)
    paint(back,[0xEDF6FF,0x92ADFF,0x4935D6],160,360,303,536) {
        light(0x4555D2,0.65,176,374,236,87,28)
    }
    paint(wing,[white,0xDBF9FF,0x8AB1FF,0x555FE3],392,190,542,431) {
        light(white,0.87,244,324,214)
        light(0x5444EF,0.74,505,416,321,111,-35)
    }
    edge(wing,6,0.8)
    paint(front,[white,0xE3F6FF,0x8DDFFF,0x9194FF,0xDB9AFF],566,347,600,817,[0,0.24,0.49,0.84,1]) {
        light(white,0.98,753,301,398,249)
        light(0x87F6FF,0.96,254,569,309,146,-31)
        light(0xFBF0FF,0.95,517,787,282,80,24)
        light(0x4769FF,0.62,823,665,249,217)
    }
    edge(front,8,1)
    light(0xFFF8FF,0.57,389,454,205,26,-34.6)
    light(0xF4D9FF,0.38,548,816,159,48,-26)
}
// E · Cove. The disc and the crescent meet to form a continuous
// outline. There are no floating pieces.
struct CoveInk {
    let sky:[Int], glow:Int, floor:Int
    let tops:[Int], base:[Int]
}
let coveInks = [
    CoveInk(sky:[0x5B214E,0x250E28,0x150C1F],glow:0xF2225A,floor:0xF23921,
            tops:[0xFFFDF2,0xFFEAB6,0xFFA030,0xF53A18],base:[0xFFFFEF,0xFFEEAA,0xFFA654,0xFF4A68,0xDB247D]),
    CoveInk(sky:[0x28272A,0x161518,0x121114],glow:0xAF3742,floor:0xB61921,
            tops:[0xFFFFEF,0xFFE1A6,0xFFA23C,0xEA5318],base:[0xFFFDED,0xFFE599,0xFFA853,0xF04C5B,0xBD246D]),
    CoveInk(sky:[0x342C37,0x251C2A,0x120D17],glow:0x5E336B,floor:0x6B477C,
            tops:[0xFFF5FF,0xF8DBFF,0xCD9FE1,0xAC72BF],base:[0xFFF4FF,0xE8BEF3,0xD494EB,0xBD76DA,0x9350B2]),
    CoveInk(sky:[0x184B53,0x032731,0x02101D],glow:0x08A6BB,floor:0x01D99C,
            tops:[0xF6FFFF,0xB3FFEB,0x26EFCE,0x05B88A],base:[0xF8FFFF,0xAEFFED,0x20FBD0,0x06C1D9,0x0690B8]),
    CoveInk(sky:[0x312573,0x181349,0x130B2B],glow:0x674DFF,floor:0xAD34FB,
            tops:[0xFFFFFE,0xDFEEFF,0x6FA1FF,0x575BEA],base:[0xFFFFFF,0xC3E9FF,0x7AA3FF,0x8A56F2,0xAD2FBF]),
    CoveInk(sky:[0x552542,0x2C1024,0x1F0D25],glow:0xFF449D,floor:0xFF1457,
            tops:[0xFFF6FC,0xFFCBE9,0xFC76B1,0xE1297B],base:[0xFFF2FA,0xFFC9D4,0xFF78B1,0xEA2A89,0xAA1F9D])
]
func cove(_ style:Int) {
    let k=coveInks[style], t=k.tops, b=k.base
    linear(box(-300,-300,1624,1624),k.sky,531,0,509,1007)
    light(k.glow,0.41,392,245,575,560)
    light(k.floor,0.32,639,698,506,402)
    let sun=oval(491,366,199)
    let cradle=path("""
    M 143 439 C 143 374 206 364 247 422
    C 306 503 375 525 477 525
    C 595 525 674 449 730 338
    C 767 264 856 293 876 389
    C 913 631 759 841 515 841
    C 300 841 143 681 143 445 Z
    """)
    light(b[2],0.35,433,390,386,374)
    light(b[3],0.67,541,768,463,222)
    paint(sun,t,438,192,516,573) {
        light(t[0],0.52,430,260,160)
        light(t[3],0.9,503,525,233,125,-6)
    }
    edge(sun,6,0.76)
    paint(cradle,b,467,456,563,862,[0,0.23,0.52,0.82,1]) {
        light(b[0],0.99,668,478,364,138,-43)
        light(b[0],0.65,272,513,280,140,38)
        light(b[2],0.85,147,676,198)
        light(b[4],0.67,838,726,270)
        light(b[1],0.55,409,793,242,71,16)
    }
    edge(cradle,8,0.97)
    light(b[1],0.42,736,382,154,68,-58)
    light(b[2],0.48,374,802,193,59,24)
}
// F · Coil. The strip makes a single inward turn. Its end folds underneath.
func coil() {
    linear(square,[0xE8FF9A,0xBDF836,0x83DD19],415,0,593,1024)
    light(0xF7FFB0,0.84,959,211,699)
    light(0x33E878,0.69,187,990,856)
    let strip=path("""
    M 514 153 L 707 153 C 795 153 864 222 864 310
    L 864 584 C 864 761 760 871 580 871
    L 442 871 C 270 871 160 762 160 588
    L 160 441 C 160 268 265 153 445 153 Z
    M 424 339 C 364 339 331 376 331 439
    L 331 576 C 331 654 372 694 447 694
    L 581 694 C 654 694 696 654 696 574
    L 696 339 Z
    """)
    let tab=path("""
    M 676 153 L 707 153 C 795 153 864 222 864 310
    L 864 499 C 864 399 808 339 746 339
    C 630 339 600 384 600 470 L 600 531 Q 600 585 546 585
    L 484 585 Q 430 585 430 531 L 430 401
    C 430 246 543 153 676 153 Z
    """)
    at(512,512,0.94,-13) {
        at(-512,-512) {
            paint(strip,[0x0C4A3C,0x052E28,0x000E19],310,180,548,822) {
                light(0x009D67,0.95,155,298,325)
                light(0x087D66,0.82,811,739,332)
                light(0x05131E,0.99,501,232,268)
            }
            edge(strip,6,0.33)
            paint(tab,[0x069B64,0x006450,0x032B2B],499,147,606,536) {
                light(0x0AF18C,0.74,566,145,260,128,-30)
                light(0x020B0E,0.77,824,245,217)
            }
            edge(tab,6,0.36)
        }
    }
}
func glyph(_ id:String,_ style:Int) {
    if id=="D" { at(512,512,1.04) { at(-512,-496) { pleat() } } }
    else if id=="E" { at(512,512,1,-12) { at(-512,-508) { cove(style) } } }
    else { coil() }
}
let exportCompanions = CommandLine.arguments.contains("--companions")
let letters = ["A","B","C","D","E","F"]
let masters=letters.map{icon($0)}
if !exportCompanions { for (id,im) in zip(letters,masters) { save(id,im) } }

// Presentation only. The square masters above never get a device mask.
func squircle(_ x:G,_ y:G,_ s:G) -> Path {
    let q=path("""
    M 512 0 L 658 0 C 767 0 823 0 885 31
    C 931 54 970 93 993 139 C 1024 201 1024 257 1024 366
    L 1024 658 C 1024 767 1024 823 993 885
    C 970 931 931 970 885 993 C 823 1024 767 1024 658 1024
    L 366 1024 C 257 1024 201 1024 139 993
    C 93 970 54 931 31 885 C 0 823 0 767 0 658
    L 0 366 C 0 257 0 201 31 139
    C 54 93 93 54 139 31 C 201 0 257 0 366 0 Z
    """)
    var t=CGAffineTransform(translationX:x,y:y).scaledBy(x:s/1024,y:s/1024)
    return q.copy(using:&t)!
}
func tile(_ img:CGImage,_ x:G,_ y:G,_ size:G,_ glass:Bool=false,_ lifted:Bool=true) {
    let mask=squircle(x,y,size)
    if lifted {
        shadow(size*0.082,size*0.039,0x171021,0.09) { fill(squircle(x+1,y+1,size-2),white) }
        shadow(size*0.013,size*0.004,0x171021,0.055) { fill(squircle(x+1,y+1,size-2),white) }
    }
    within(mask) { image(img,x,y,size) }
    stroke(mask,ink,max(0.7,size*0.0018),0.056)
    if glass {
        at(x,y,size/1024) {
            let q=squircle(0,0,1024)
            within(q) {
                edge(q,14,0.83)
                let lower=q.copy(strokingWithWidth:25,lineCap:.round,lineJoin:.round,miterLimit:1)
                within(lower) {
                    light(white,0.36,938,935,196)
                    light(white,0.34,86,91,195)
                }
                stroke(q,white,4,0.27)
            }
        }
    }
}
// A drawn wordmark: short crossbar, round terminals, a low scooped u.
func tuck(_ x:G,_ y:G,_ h:G,_ rgb:Int) {
    at(x,y,h/106) {
        stroke(path("M 13 15 L 72 15 M 42 15 L 42 92"),rgb,26)
        stroke(path("M 82 44 L 82 70 C 82 101 130 101 130 70 L 130 44 M 130 67 L 130 92"),rgb,24)
        stroke(path("M 209 82 C 197 101 162 95 162 67 C 162 39 197 33 209 51"),rgb,24)
        stroke(path("M 241 13 L 241 92 M 243 76 L 282 42 M 261 61 L 285 92"),rgb,24)
    }
}
@discardableResult
func label(_ str:String,_ x:G,_ baseline:G,_ size:G,_ weight:NSFont.Weight,_ rgb:Int,_ anchor:G=0,_ tracking:G=0,_ alpha:G=1) -> G {
    let f=NSFont.systemFont(ofSize:size,weight:weight)
    let a=NSAttributedString(string:str,attributes:[.font:f,.foregroundColor:NSColor(cgColor:color(rgb,alpha))!,.kern:tracking])
    let line=CTLineCreateWithAttributedString(a)
    let w=G(CTLineGetTypographicBounds(line,nil,nil,nil))
    group {
        c.translateBy(x:x-anchor*w,y:baseline); c.scaleBy(x:1,y:-1)
        c.textMatrix = .identity; c.textPosition = .zero
        CTLineDraw(line,c)
    }
    return w
}
let names=["Pip","Kip","Pea","Pleat","Cove","Coil"]
func contact() {
    c=canvas(1728,1472)
    fill(box(0,0,1728,1472),0xF1F0EE)
    tuck(100,69,61,ink)
    label("iPhone icons",1628,93,31,.semibold,ink,1,-0.7)
    label("Large and 60 px",1628,130,26,.regular,0x69676E,1,-0.2)
    fill(box(100,176,1528,1),0xD4D3D0)
    for (i,im) in masters.enumerated() {
        let x=100+G(i%3)*536, y=233+G(i/3)*614
        tile(im,x,y,456)
        label(letters[i],x+2,y+527,34,.medium,0x88868B,0,-0.7)
        label(names[i],x+56,y+527,38,.semibold,ink,0,-1)
        tile(im,x+396,y+484,60)
    }
    save("contact",c.makeImage()!)
}
if !exportCompanions { contact() }

// The status bar and phone are drawn here so no device or app images are needed.
func status(_ rgb:Int) {
    label("9:41",73,36,17,.semibold,rgb,0.5,0.1)
    fill(box(138,11,126,37,18.5),0x020203)
    fill(oval(245,29.5,7),0x0A0A10)
    fill(oval(245,29.5,4),0x101120)
    light(0x454466,0.53,244,28,2.7)
    at(288,23) {
        for i in 0..<4 {
            let h=G(i)*2.4+4
            fill(box(G(i)*4.75,12-h,3.5,h,1.15),rgb)
        }
        at(32.7,11.9) {
            for r:G in [3.15,6.5,10] {
                let arc=CGMutablePath()
                arc.addArc(center:.zero,radius:r,startAngle:-2.34,endAngle:-0.80,clockwise:false)
                stroke(arc,rgb,2.3)
            }
            fill(oval(0,-1.5,1.28),rgb)
        }
        stroke(box(48,0.5,24.4,11.8,3.4),rgb,1,0.42)
        fill(box(49.5,2,21.4,8.8,2.25),rgb)
        fill(box(73.7,4.3,1.6,4.2,0.75),rgb,0.52)
    }
}
// A close crop of the upper part of the Home Screen. Fine bands of light
// follow the physical rim. The display uses its own 402-point coordinate space.
func phone(_ app:CGImage,_ night:Bool) {
    let shell=box(-12,-12,426,898,74)
    shadow(94,28,0x05020C,0.34) { fill(shell,0x191720) }
    for (y,h) in [(158,38),(227,68),(312,68)] {
        linear(box(-15,G(y),6,G(h),2),[0x070708,0xCDCBCD,0x4B4750,0x201F24,0x75737B,0x111115],-15,G(y),-15,G(y+h),[0,0.05,0.13,0.68,0.93,1])
    }
    fill(shell,0x141419)
    linear(box(-11.5,-11.5,425,897,73.5),[0x414145,0xCFCBCD,0x767579,0x4A494D,0x5D5C61],0,-12,8,93,[0,0.08,0.38,0.76,1])
    within(shell) {
        light(white,0.9,1,24,7,52,32)
        light(0x100F18,0.6,80,-10,76,7)
        light(white,0.38,-11,238,2,306)
        fill(box(-12,85,6,3),0x1D1D22,0.78)
        fill(box(90,-12,3,5),0x19191F,0.72)
    }
    stroke(box(-9.4,-9.4,420.8,892.8,71.4),0x161516,1.25)
    stroke(box(-8.7,-8.7,419.4,891.4,70.7),0xE6E6E6,0.6,0.6)
    fill(box(-8.5,-8.5,419,891,70.5),0x050507)
    let screen=box(0,0,402,874,62)
    within(screen) {
        if night {
            linear(screen,[0x74405F,0xED8A78,0xFEC171],35,0,206,358)
            light(0xF8A5B4,0.51,29,63,240)
        } else {
            linear(screen,[0x28236D,0x7772EF,0xF1BBE5],-10,9,137,321)
            light(0x41B7FC,0.73,350,57,306)
        }
        let back=path("M -20 224 C 40 270 130 270 232 161 C 313 75 374 75 438 71 L 440 900 L -20 900 Z")
        let mid=path("M -20 262 C 55 317 188 267 259 217 C 361 146 421 225 453 245 L 453 902 L -20 902 Z")
        let front=path("M -20 384 C 72 285 132 317 216 348 C 271 369 356 338 434 260 L 434 903 L -20 903 Z")
        paint(back,night ? [0xFDD6A6,0xF76346,0xBD2546] : [0xFBD0F5,0x9C90FF,0x3533AF],157,186,197,311) {
            light(night ? 0xFFFFC4:0xBBEDFF,0.84,161,216,188,43,-32)
        }
        paint(mid,night ? [0xFF825D,0xBB295B,0x601C4A] : [0x88BCFF,0x4C5CE2,0x261D8F],124,259,151,359) {
            light(night ? 0xFFD677:0xFFD4F8,0.78,33,273,173,38,6)
        }
        linear(front,night ? [0x833058,0x39132B] : [0x4D49BD,0x171B5F],160,322,137,432)
        status(white)
        shadow(10,3,0x170722,0.19) { fill(squircle(31,87,58),0x161616) }
        tile(app,30,86,60,true,false)
        shadow(4,0.8,0x111126,0.52) {
            label("Tuck",60,163,12.1,.medium,white,0.5,0.02)
        }
    }
    stroke(screen,white,0.48,0.21)
}
func sheet(_ id:String) {
    let night=id=="E"
    let idx=night ? 4 : 0
    let previews=[masters[idx]]+(1...5).map { icon(id,$0) }
    let fg=night ? 0xFFFBF6:ink
    let muted=night ? 0xC2BDC7:0x58565D
    c=canvas(2160,1480)
    let board=box(0,0,2160,1480)
    fill(board,night ? 0x151217:0xF7F5F2)
    light(night ? 0x88305B:0xFFDBC6,night ? 0.22:0.47,312,376,655,614)
    let panel=box(1280,0,880,1480)
    paint(panel,night ? [0x341B32,0x963D4F,0xFFA573]:[0xE7E2FA,0xBFC0F7,0x777BDA],1880,0,1420,1480) {
        light(night ? 0xFB855C:0xFFF5E6,0.6,2200,459,894,783)
        light(night ? 0xCE4F42:0x8D96F6,0.59,1191,594,676,803)
    }
    label(letters[idx],108,106,34,.semibold,fg)
    label("/",154,106,34,.regular,fg,0,0,0.42)
    label(names[idx],192,106,34,.semibold,fg,0,-0.66)
    label(night ? "Glyph":"Character",1172,105,28,.medium,muted,1,-0.35)
    label("Home Screen",1368,105,28,.medium,fg,0,-0.35)
    tile(previews[0],124,185,418,true)
    tuck(655,301,174,fg)
    fill(box(108,690,1064,1.5),fg,0.16)
    let captions=night ? ["Default","Dark","Tinted","Lagoon","Iris","Lychee"]:["Default","Dark","Tinted","Iris","Mint","Guava"]
    for i in 0..<6 {
        let x=268+G(i%3)*372, y=770+G(i/3)*338
        tile(previews[i],x-104,y,208,true)
        label(captions[i],x,y+261,30,.medium,fg,0.5,-0.4)
    }
    within(panel) { at(1456,301,3.78) { phone(previews[0],night) } }
    save("sheet-"+id,c.makeImage()!)
}
if !exportCompanions { sheet("A")
    sheet("E") }

// Pip's family. Each companion is defined by an outer profile, a personal
// variation of the upward curl and its own pair of eyes. Return transparent
// artwork so the same companion can be reused in search results or reminders.
func companion(_ index:Int) -> CGImage {
    if index==0 { return character("A") }
    let old=c; c=canvas(1024,1024,true)
    func friend(_ a:[Int],_ degrees:G,_ profile:String,_ arm:String,_ face:()->Void) {
        let form=path(profile), fold=path(arm)
        at(512,512,1,degrees) {
            at(-512,-512) {
                paint(form,[a[1],a[2],a[3],a[5]],360,151,564,743) {
                    light(a[0],0.94,168,393,255,411,20)
                    light(a[3],0.91,457,467,278,237)
                    light(a[1],0.85,670,176,256,210)
                    light(a[4],0.75,798,510,220)
                    light(a[6],0.74,546,644,380,103,-24)
                    paint(fold,[a[0],a[1],a[2],a[4]],808,454,394,805) {
                        light(a[4],0.8,226,674,273,204)
                        light(a[1],0.8,515,601,300,82,-25)
                        light(a[2],0.8,607,841,366,97)
                    }
                }
                stipple(form,UInt32(index*78566))
                grain(31)
                face()
            }
        }
    }
    switch index {
    case 1: // Passport, peeking out from a folded cover
        friend(iris,-10,"""
        M 181 337 Q 181 170 351 170 L 587 170
        C 692 170 706 197 733 288 C 760 373 866 351 866 469
        L 866 642 Q 866 845 664 845 L 382 845 Q 181 845 181 644 Z
        ""","""
        M 150 576 C 285 781 723 585 751 324 L 963 291 L 981 953 L 125 953 Z
        """) { eyes(485,444,155,76,109,8,3) }
    case 2: // Receipt, a rippled top and a very alert glance
        friend(rose,7,"""
        M 190 423 C 128 238 248 162 364 230
        C 398 251 410 241 434 205 C 488 119 595 120 642 214
        C 662 253 670 262 713 252 C 875 211 920 344 847 476
        C 790 580 899 772 707 831 C 589 868 392 875 284 820
        C 119 736 226 530 190 423 Z
        ""","""
        M 161 476 C 154 638 469 764 872 403 L 930 864 L 149 900 Z
        """) { eyes(566,451,145,78,122,-15) }
    case 3: // Headphones, a soft double lobe
        friend(lagoon,-6,"""
        M 222 393 C 248 232 360 159 513 159
        C 672 159 765 233 798 392
        C 807 432 910 465 910 622 C 910 806 801 878 660 824
        C 565 788 490 778 394 822 C 226 899 114 792 114 621
        C 114 467 215 439 222 393 Z
        ""","""
        M 90 543 C 175 699 542 744 835 424 L 925 390 L 926 915 L 106 905 Z
        """) { eyes(515,435,154,78,59,7,1) }
    case 4: // Laptop charger, the two rounded prongs turn into ears
        friend(sky,8,"""
        M 244 309 L 244 227 C 244 112 412 112 412 227 L 412 284
        C 412 340 603 340 603 284 L 603 227 C 603 112 771 112 771 227 L 771 308
        C 771 381 892 390 892 576 C 892 765 757 871 515 871
        C 271 871 135 758 135 576 C 135 391 244 381 244 309 Z
        ""","""
        M 92 456 C 179 695 586 787 855 479 L 941 382 L 987 900 L 66 940 Z
        """) { eyes(466,515,143,76,46,1,2) }
    default: // Drill, a short rounded snout
        friend(honey,-4,"""
        M 137 385 C 137 253 274 179 553 179
        C 796 179 906 258 906 414 C 906 520 804 567 735 618
        C 651 681 681 856 502 856 L 382 856 C 205 856 262 701 225 610
        C 192 530 137 505 137 385 Z
        ""","""
        M 98 450 C 231 744 612 645 938 335 L 903 920 L 128 940 Z
        """) { eyes(419,406,147,81,83,10) }
    }
    let img=c.makeImage()!; c=old
    return img
}
func roundArrow(_ x:G,_ y:G,_ color:Int) {
    at(x,y) { stroke(path("M -2 -4 L 2 0 L -2 4"),color,1.9) }
}
func placeSymbol(_ i:Int,_ x:G,_ y:G,_ rgb:Int) {
    at(x,y) {
        if i==0 {
            stroke(path("M -6 6 L -4.7 6 L -4.7 -5 Q -4.7 -6.3 -3.4 -6.3 L 3.4 -6.3 Q 4.7 -6.3 4.7 -5 L 4.7 6 L 6 6"),rgb,1.5)
            fill(oval(1.7,0,1),rgb)
        } else if i==1 {
            stroke(path("M -7 5 L -7 -5 M -7 3 L 7 3 L 7 5 M -7 0 L 7 0 L 7 3"),rgb,1.65)
            fill(box(-5.6,-3.6,3.6,2.5,1),rgb)
            fill(box(-1,-4,8,4,1.5),rgb)
        } else {
            stroke(box(-6,-6,12,9,1.3),rgb,1.5)
            stroke(path("M 0 3 L 0 6 M -3 6 L 3 6"),rgb,1.65)
        }
    }
}
func appScreen() {
    let art=(0...5).map{companion($0)}
    let paper=0xF6F5F3, text=0x161623, quiet=0x646572, blue=0x2438E0
    fill(box(0,0,402,874),paper)
    status(0x060608)
    tuck(20,72,35,text)
    stroke(oval(369.5,89.5,10.6),text,1.95)
    label("?",369.5,95,15,.bold,text,0.5)
    for (i,name) in ["Hallway","Bedroom","Desk"].enumerated() {
        let x:G=[18,119,232][i], w:G=[94,106,77][i]
        let chip=box(x,126,w,34,17)
        fill(chip,white)
        stroke(chip,ink,0.55,0.075)
        placeSymbol(i,x+18,143,text)
        label(name,x+31,148,13.6,.medium,text,0,-0.16)
    }
    label("All",342,148,15,.semibold,blue,0,-0.3)
    roundArrow(371.5,142.7,blue)
    let reminder=box(17,175,368,46,17)
    fill(reminder,0xFCE8ED)
    image(art[2],25,180,36)
    label("Headphones warranty",68,203.5,14.6,.semibold,text,0,-0.28)
    label("Expires Jan 17",354,203.5,14.2,.medium,0xBA224D,1,-0.18)
    roundArrow(368,198,0xBA224D)

    let names=["Car keys","Passport","Headphones receipt","Headphones","Laptop charger","Cordless drill"]
    let places=["Hallway · Top drawer","Bedroom safe · Blue folder","Desk · Second drawer","Backpack · Front pocket","Desk · Cable box","Garage · Red toolbox"]
    for i in 0..<6 {
        let x:G=i%2==0 ? 17:207, y=235+G(i/2)*175
        let card=box(x,y,178,163,23)
        shadow(7,2,0x332D41,0.036) { fill(card,white) }
        stroke(card,ink,0.5,0.05)
        let cx=x+89
        image(art[i],cx-53,y+1,106)
        label(names[i],cx,y+119,i==2 ? 15.5:16.3,.semibold,text,0.5,-0.36)
        label(places[i],cx,y+140,12.8,.regular,quiet,0.5,-0.14)
    }
    // The app's two native home actions keep their usual position.
    let search=box(17,777,297,56,28)
    shadow(19,5,0x17172C,0.12) { fill(search,white) }
    linear(search,[0xFFFFFF,0xFDFDFF,0xF9F9FB],100,777,100,833)
    stroke(search,white,1.4,0.86)
    stroke(oval(43,803.5,7.3),blue,2.25)
    stroke(path("M 48.5 809 L 54 814.5"),blue,2.45)
    label("Where did I put…",66,811,17.4,.regular,0x585C74,0,-0.28)
    let camera=oval(356,805,29)
    shadow(15,4,blue,0.22) { fill(camera,blue) }
    linear(camera,[0x4A61FF,0x2438E0,0x152AD9],353,776,357,834)
    within(camera) {
        stroke(camera,white,2.8,0.30)
        light(0x869AFF,0.75,343,780,19,4,-24)
    }
    at(356,805) {
        fill(path("""
        M -10 -7 L -7 -7 Q -6 -7 -5 -9 Q -4 -11 -2 -11 L 2 -11 Q 4 -11 5 -9 Q 6 -7 7 -7
        L 10 -7 Q 14 -7 14 -3 L 14 6 Q 14 10 10 10 L -10 10 Q -14 10 -14 6 L -14 -3 Q -14 -7 -10 -7 Z
        """),white)
        stroke(oval(0,1,5.45),blue,1.9)
        fill(oval(9,-3,1.05),blue)
    }
    fill(box(134,861,134,5,2.5),0x09090A)
}
func appPreview() {
    c=canvas(1206,2622)
    at(0,0,3) { appScreen() }
    save("app-preview",c.makeImage()!)
}
if exportCompanions {
    let labels = ["keys", "passport", "receipt", "headphones", "charger", "drill"]
    try FileManager.default.createDirectory(atPath:"companions",withIntermediateDirectories:true)
    for (i,name) in labels.enumerated() { save("companions/"+name,companion(i)) }
} else { appPreview() }
