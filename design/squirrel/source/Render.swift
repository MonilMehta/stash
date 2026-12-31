import AppKit
func position(_ mark:Logo,_ draw:()->Void){
    let s=mark.offset[2]
    move(50+mark.offset[0],50+mark.offset[1],s){
        g.translateBy(x:-50,y:-50)
        draw()
    }
}
func edge(_ v:V,_ strength:D){
    clip(v){
        let shape=v.copy(strokingWithWidth:0.5,lineCap:.round,lineJoin:.round,miterLimit:1)
        let b=v.boundingBoxOfPath
        grad(shape,[white.a(strength),white.a(0),black.a(0.10)],b.minX,b.minY,b.midX,b.maxY)
    }
}
func render(_ mark:Logo, _ variant:[Ink]?=nil,_ file:String?=nil)->CGImage{
    let colors=variant ?? mark.palette
    let im=paint(100,100,30.72){
        colors[0].apply(sq)
        position(mark){
            for (i,l) in mark.layers.enumerated(){
                let v=l.vector
                let shadow=variant==nil ? col(mark.shadow):black
                let a=variant==nil ? mark.opacity:0.24
                let layerShadow = (mark.id == "A" || mark.id == "D") && i==1
                if mark.id != "B" || i != 2{
                    shade(shadow.a(a),3.8,0.1,1.8){fill(v,shadow)}
                    shade(shadow.a(a*0.75),1,0,0.55){fill(v,shadow)}
                    if layerShadow {shade(shadow.a(a),2,-0.5,0.7){fill(v,shadow)}}
                }
                colors[l.ink].apply(v)
                edge(v,l.ink==1 ? 0.38:0.27)
            }
        }
    }
    let master=paint(1024,1024){image(im,0,0,1024,1024)}
    if let file=file {save(file,master)}
    return master
}
