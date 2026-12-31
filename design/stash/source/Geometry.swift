import AppKit

// Coordinates use a 100-unit grid with a top left origin.
func rotated(_ v:V,_ degrees:D,_ x:D=50,_ y:D=50) -> V {
    var t = CGAffineTransform(translationX:x,y:y).rotated(by:degrees * .pi/180).translatedBy(x:-x,y:-y)
    return v.copy(using:&t)!
}
func offset(_ v:V,_ dx:D,_ dy:D) -> V {
    var t=CGAffineTransform(translationX:dx,y:dy)
    return v.copy(using:&t)!
}
func scaled(_ v:V,_ s:D,_ x:D=50,_ y:D=50) -> V {
    var t=CGAffineTransform(translationX:x,y:y).scaledBy(x:s,y:s).translatedBy(x:-x,y:-y)
    return v.copy(using:&t)!
}
// Round any polygon. Each corner is specified by its vertex and the
// setback along the two adjacent sides. Q joins are tangent to both sides.
func corners(_ vertices:(D,D,D)...) -> V {
    let p=CGMutablePath(), n=vertices.count
    for (i,vertex) in vertices.enumerated(){
        let (x,y,d)=vertex
        func toward(_ k:Int) -> CGPoint {
            let b=vertices[(k+n)%n]
            let f=d/hypot(b.0-x,b.1-y)
            return pt(x+(b.0-x)*f,y+(b.1-y)*f)
        }
        if i==0 {p.move(to:toward(-1))} else {p.addLine(to:toward(i-1))}
        p.addQuadCurve(to:toward(i+1),control:pt(x,y))
    }
    p.closeSubpath()
    return p
}
func trace(_ line:String,_ weight:D,_ cap:CGLineCap = .round) -> V {
    path(line).copy(strokingWithWidth:weight,lineCap:cap,lineJoin:.round,miterLimit:2)
}
let panel=col(0xf2f1ec), graphite=col(0x191b22)

