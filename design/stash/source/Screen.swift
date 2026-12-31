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
func device(_ appIcon:CGImage){
    // Curved rim, speaker and screen, all measured from the top-left of the glass.
    let body=box(-13,-13,416,870,65)
    shade(col(0x010029,0.42),28,3,18){fill(body,black)}
    for i:D in [135,194,263]{
        let button=box(-15.6,i,5,i==135 ? 28:54,2)
        grad(button,[col(0x1e202a),col(0x797b85),col(0x171a24)],-16,i,-11.5,i)
    }
    grad(body,[col(0x242735),col(0x9396a3),col(0x222532),col(0x454857),col(0x999dab),col(0x353743)],-12,38,398,0,[0,0.024,0.12,0.8,0.977,1])
    stroke(body,white.a(0.44),0.46)
    stroke(box(-12,-12,414,868,64),black.a(0.7),0.62)
    stroke(box(-10.7,-10.7,411.4,865.4,62.7),white.a(0.34),0.7)
    fill(box(-9,-9,408,862,61),col(0x030406))
    fill(box(144,-8.4,102,2.1,1),col(0x23242a))
    fill(box(145,-8.2,100,1.5,0.75),col(0x111218))
    clip(box(0,0,390,844,52)){
        wallpaper()
        status(white)
        for (i,name) in ["Calendar","Weather","Clock","Camera","Notes","Stash","Maps","Reminders","Mail","Books","Fitness","Music"].enumerated(){
            let x=D(i%4)*89+31.5,y=D(i/4)*99+77
            masked(name == "Stash" ? appIcon : neighbor(name),x,y,60)
            shade(black.a(0.65),3.5,0,1){text(name,x+30,y+72,12,white,.medium,.mid,-0.15)}
        }
    }
}
