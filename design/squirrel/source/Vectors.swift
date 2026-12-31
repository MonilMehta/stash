import AppKit

// Flat, background-free artwork for use outside the app icons.
// All lettering is outlined. Any holes stay transparent, even on colored paper.
private func value(_ n:D)->String {
    if n==D(Int(n)){return String(Int(n))}
    return String(Double((n*10000).rounded()/10000))
}
private func element(_ shape:Shape, _ hex:Int,_ x:D=0)->String {
    let color=String(format:"#%06X",hex)
    let attr=(x==0 ? "" : " transform=\"translate(\(value(x)) 0)\"")+" fill=\"\(color)\""
    var d=shape.d.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
    if d.hasPrefix("circle ") {
        let t=d.split(separator:" ")
        return "  <circle\(attr) cx=\"\(t[1])\" cy=\"\(t[2])\" r=\"\(t[3])\"/>"
    }
    if !shape.eye.isEmpty {
        let a=shape.eye
        let x=value(a[0]-a[2]), y=value(a[1]), r=value(a[2]), xx=value(a[0]+a[2])
        d+=" M \(x) \(y) A \(r) \(r) 0 1 0 \(xx) \(y) A \(r) \(r) 0 1 0 \(x) \(y) Z"
    }
    return "  <path\(attr) d=\"\(d)\"/>"
}
private func svg(_ name:String,_ title:String,_ box:String,_ body:String){
    let content="""
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="\(box)" fill-rule="evenodd">
      <title>\(title)</title>
    \(body)
    </svg>

    """
    try! content.write(toFile:"source/"+name+".svg",atomically:false,encoding:.utf8)
}
private func symbolSVG(_ a:Logo)->String{
    a.layers.map{element($0,a.palette[$0.ink].solid)}.joined(separator:"\n")
}
func vectors(){
    for mark in setOfIcons{
        svg("mark-"+mark.id,"Squirrel — "+mark.name,"0 0 100 100",symbolSVG(mark))
    }
    let type=letters.map{element($0.1,$0.1.ink==1 ? ember:chestnut,$0.0)}.joined(separator:"\n")
    svg("wordmark","Squirrel","-1 -5 357 97",type)
    let group="""
      <g transform="translate(-132.17 -29.5) scale(1.2763)">
    \(symbolSVG(cache))
      </g>
    \(type)
    """
    svg("lockup-A","Squirrel","-120 -15 478 109",group)
}
