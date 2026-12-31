import AppKit

// Keep SVG coordinates in the original drawing grid, including the exact
// cubic and quadratic curves. Round only on output (0.0001 grid units).
private func number(_ x:D) -> String {
    let y=(x*10000).rounded()/10000
    return y.rounded()==y ? String(Int(y)) : String(Double(y))
}
private func hex(_ c:Int)->String {String(format:"#%06X",c)}
private func dataForPath(_ v:V) -> String {
    var result=[String]()
    v.applyWithBlock { el in
        let p=el.pointee.points
        func point(_ i:Int)->String {number(p[i].x)+" "+number(p[i].y)}
        switch el.pointee.type {
        case .moveToPoint: result.append("M"+point(0))
        case .addLineToPoint: result.append("L"+point(0))
        case .addQuadCurveToPoint: result.append("Q"+point(0)+" "+point(1))
        case .addCurveToPoint: result.append("C"+point(0)+" "+point(1)+" "+point(2))
        case .closeSubpath: result.append("Z")
        @unknown default: fatalError()
        }
    }
    return result.joined(separator:" ")
}

var vector:Drawing?
final class Drawing {
    var defs=[String](), layers=[String]()
    var name:String { "p\(defs.count+1)" }

    func solid(_ v:V,_ color:Int) {
        layers.append("<path fill=\"\(hex(color))\" d=\"\(dataForPath(v))\"/>")
    }
    func open(_ v:V) {
        let id=name
        defs.append("<clipPath id=\"\(id)\"><path d=\"\(dataForPath(v))\"/></clipPath>")
        layers.append("<g clip-path=\"url(#\(id))\">")
    }
    func close() {layers.append("</g>")}
    func gradient(_ v:V,_ colors:[Int],_ x:D,_ y:D,_ xx:D,_ yy:D,_ pos:[D]?,_ alpha:[D]?=nil,_ width:D?=nil) {
        let id=name
        var body="<linearGradient id=\"\(id)\" gradientUnits=\"userSpaceOnUse\" x1=\"\(number(x))\" y1=\"\(number(y))\" x2=\"\(number(xx))\" y2=\"\(number(yy))\">"
        for (i,c) in colors.enumerated(){
            let p=pos?[i] ?? D(i)/D(colors.count-1)
            let opacity=alpha.map {" stop-opacity=\"\(number($0[i]))\""} ?? ""
            body+="<stop offset=\"\(number(p))\" stop-color=\"\(hex(c))\"\(opacity)/>"
        }
        defs.append(body+"</linearGradient>")
        let style=width.map { "fill=\"none\" stroke-width=\"\(number($0))\" stroke-linejoin=\"round\" stroke" } ?? "fill"
        layers.append("<path \(style)=\"url(#\(id))\" d=\"\(dataForPath(v))\"/>")
    }
    func atmosphere(_ amount:D) {
        let id=name
        defs.append("<radialGradient id=\"\(id)\" cx=\"15%\" cy=\"0%\" r=\"79%\"><stop stop-color=\"#FFF\" stop-opacity=\"\(number(amount))\"/><stop offset=\"1\" stop-color=\"#FFF\" stop-opacity=\"0\"/></radialGradient>")
        layers.append("<rect width=\"100\" height=\"100\" fill=\"url(#\(id))\"/>")
    }
    func edge(_ v:V,_ bright:D,_ w:D) {
        let b=v.boundingBoxOfPath
        open(v)
        gradient(v,[0xffffff,0xffffff,0],b.midX-5,b.minY,b.midX+2,b.maxY,nil,[bright,0.04,0.09],w)
        close()
    }
    func shadow(_ v:V,_ color:Int,_ h:D,_ strength:D) {
        // Separate vector shadow layers are editable even if the importer
        // does not support SVG drop-shadow shortcuts.
        for (blur,x,y,alpha):(D,D,D,D) in [(2.15,0.18,2.45,0.25),(0.565,0,0.63,0.21)] {
            let id=name
            defs.append("<filter id=\"\(id)\" x=\"-50%\" y=\"-80%\" width=\"200%\" height=\"260%\"><feGaussianBlur stdDeviation=\"\(number(h*blur))\"/></filter>")
            layers.append("<path opacity=\"\(number(strength*alpha))\" fill=\"\(hex(color))\" filter=\"url(#\(id))\" transform=\"translate(\(number(h*x)) \(number(h*y)))\" d=\"\(dataForPath(v))\"/>")
        }
    }
    func save(_ file:String,_ title:String,_ frame:String="0 0 100 100",_ w:Int=1024,_ h:Int=1024) {
        let svg="""
        <svg xmlns="http://www.w3.org/2000/svg" width="\(w)" height="\(h)" viewBox="\(frame)" fill-rule="evenodd">
        <title>\(title)</title>
        <defs>
        \(defs.joined(separator:"\n"))
        </defs>
        \(layers.joined(separator:"\n"))
        </svg>

        """
        try! svg.write(toFile:"source/"+file+".svg",atomically:false,encoding:.utf8)
    }
}
func exportVectors() {
    for i in 0...4 {
        let art=Drawing()
        vector=art
        _=paint(100,100){finish(i,chosen[i])}
        vector=nil
        art.save(letters[i],"Stash — "+titles[i])
    }
    let mark=Drawing()
    mark.solid(ribbon,0x12162a)
    mark.open(ribbon)
    mark.solid(crease,0xff8c18)
    mark.solid(lip,0xffd33a)
    mark.close()
    mark.save("mark-A","Stash — Fold","16 14 68 72",680,720)
    for reversed in [true,false] {
        let lockup=Drawing()
        lockup.solid(cut(capital,lettersLower),reversed ? 0xffffff:0x12162a)
        lockup.open(capital)
        lockup.solid(capClip,0xff8c18)
        lockup.solid(capFoot,0xffd33a)
        lockup.close()
        lockup.save(reversed ? "wordmark-A-reversed":"wordmark-A","Stash","-1 -1 275.3 73.3",2753,733)
    }
}

// Inspect the SVGs via a different renderer, using the files on disk.
func vectorProof(){
    save(".build/vectors",paint(1540,690){
        let names=letters+["mark-A","wordmark-A","wordmark-A-reversed"]
        fill(box(0,0,1540,690),panel)
        fill(box(760,356,780,334),col(0x12162a))
        for (i,n) in names.enumerated(){
            guard let svg=NSImage(contentsOfFile:"source/"+n+".svg"),
                  let im=svg.cgImage(forProposedRect:nil,context:nil,hints:nil) else {
                print("Cannot decode",n);continue
            }
            if i<5 {image(im,D(i)*300+42,44,256,256)}
            else if i==5 {image(im,40,429,175,185.3)}
            else { image(im,i==6 ? 258:809,i==6 ? 459:438,i==6 ? 454:670,i==6 ? 120.9:178.39) }
        }
    })
}
