import AppKit

func wallpaper(){
    let screen=box(0,0,390,844)
    grad(screen,[col(0x415374),col(0xad8795),col(0xf6b38b),col(0x403d56)],120,0,300,590,[0,0.49,0.69,1])
    glow(screen,[col(0xffdda3,0.72),col(0xffb585,0)],50,378,312)
    let colors = [[0x976578,0xe2a089],[0x664b72,0xbb7572],[0x523e63,0xae666f],[0x393457,0x8b5371],[0x262748,0x674667],[0x1a2143,0x45436b],[0x1a1f38,0x252947]]
    // A twilight wallpaper built from successively closer ridgelines.
    let lines = [
        "M 0 347 C 111 377 228 274 390 256",
        "M 0 311 C 141 315 181 443 390 378",
        "M 0 453 C 174 441 249 332 390 324",
        "M 0 389 C 134 420 213 537 390 497",
        "M 0 588 C 158 526 275 355 390 360",
        "M 0 494 C 155 495 212 649 390 675",
        "M 0 777 C 127 672 306 636 390 508"
    ]
    for (i,curve) in lines.enumerated(){
        let v=path(curve+" L 390 844 L 0 844 Z"), a=colors[i], h=v.boundingBoxOfPath.origin.y
        let x:D = i%2 == 0 ? 390 : 0
        grad(v,[col(a[1]),col(a[0])],390-x,h+30,x,h+222)
        stroke(v,white.a(0.035),0.8)
    }
    fill(screen,ink.a(0.14))
}
func status(_ c:C,_ w:D=390) {
    text("9:41",53,28,16.5,c,.semibold,.mid,-0.34)
    fill(box(w/2-61,10,122,35,18),black)
    fill(dot(w/2+43,27.5,6.5),col(0x0e0e13))
    fill(dot(w/2+43,27.5,3),col(0x0d1421))
    move(w-111,22){
        for j in 0..<4 {fill(box(D(j)*4.4,9-D(j)*2.45,3.2,3.5+D(j)*2.45,1),c)}
        f("M 22 4 Q 30 -3 38 4 L 36 6 Q 30 1 24 6 Z M 25.2 7.3 Q 30 3 34.8 7.3 L 33 9.3 Q 30 6.7 27 9.3 Z M 28 10.5 Q 30 8.7 32 10.5 L 30 13 Z",c)
        stroke(box(44,0.5,24,12,3.8),c.a(0.48),1)
        fill(box(45.6,2.1,20.8,8.8,2.3),c)
        f("M 70 4.4 Q 73 6.6 70 8.8 Z",c.a(0.62))
    }
}
let apps=["Calendar","Weather","Clock","Camera",
          "Notes","A","Mail","Maps",
          "B","Reminders","Books","C",
          "Calculator","Voice","D","Fitness",
          "Files","E","Stocks","Podcasts",
          "Compass","Photos","News","Settings"]
var stock:[String:CGImage]=[:]
func generic(_ name:String)->CGImage {
    if let im=stock[name]{return im}
    let im=neighbor(name)
    stock[name]=im
    return im
}
func screen(_ page:Int=0,_ masters:[String:CGImage]=[:]){
    clip(box(0,0,390,844)){
        wallpaper()
        status(white)
        let places=[1,4,7,10,13,15,16,19]
        let trials=["Calendar","Weather","Clock","Camera","Notes","Mail","Maps","Reminders","Books","Calculator","Voice","Fitness","Files","Stocks","Podcasts","Compass"]
        var genericIndex=0
        for i in 0..<(page>0 ? 20:24) {
            let x=D(i%4)*89+31.5, y=D(i/4)*99+77
            let label:String, icon:CGImage
            if page>0 {
                if let j=places.firstIndex(of:i){
                    let id = 8*(page-1)+j+1
                    label=String(format:"%02d",id)+"  "+studies[id-1];icon=study(id)
                } else {
                    label=trials[genericIndex];icon=generic(label);genericIndex+=1
                }
            } else {
                let name=apps[i]
                label=masters[name] == nil ? name : "Tuck "+name
                icon=masters[name] ?? generic(name)
            }
            masked(icon,x,y,60)
            shade(black.a(0.78),3.5,0,1) {
                text(label,x+30,y+72,page>0 ? 11.5:12,white,.medium,.mid,-0.15)
            }
        }
        fill(box(157,673,76,29,15),white.a(0.17))
        stroke(box(157,673,76,29,15),white.a(0.10),0.65)
        stroke(dot(174,687,4.1),white,1.4)
        l("M 177 690 L 180 693",white,1.4)
        text("Search",204.5,687.3,12.5,white,.medium,.mid,-0.15)
        let dock=box(12,724,366,100,43)
        grad(dock,[white.a(0.24),white.a(0.13)],40,724,55,824)
        stroke(dock,white.a(0.34),0.7)
        for (i,n) in ["Phone","Browser","Messages","Music"].enumerated(){
            masked(generic(n),31.5+D(i)*89,744,60)
        }
    }
}
func sketchBoard() {
    save("process/01-sketches",paint(1230,884) {
        fill(box(0,0,1230,884),col(0x121421))
        for i in 0..<3 {
            move(16+D(i)*404,20){
                clip(box(0,0,390,844,49)){screen(i+1)}
            }
        }
    })
}
