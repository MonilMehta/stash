import AppKit

// Stand-in utilities for testing the marks alongside familiar iPhone subjects.
func neighbor(_ name: String) -> CGImage {
    paint(100,100,2.4) {
        func field(_ top: Int, _ bottom: Int) {
            grad(sq,[col(top),col(bottom)],50,0,50,100)
        }
        func paper(_ v: V) {
            shade(col(0x001f50,0.16),3,0,2) { fill(v,white) }
            grad(v,[white,col(0xf1f5fc)],50,23,50,82)
        }
        func ray(_ d: D, _ a: D, _ b: D, _ color: C, _ w: D) {
            tilt(50,50,d) { fill(box(50-w/2,50-b,w,b-a,w/2),color) }
        }
        switch name {
        case "Calendar":
            field(0xffffff,0xf4f5f8)
            text("Sun",50,21,19,col(0xec3933),.semibold,.mid)
            text("27",50,58,66,col(0x131315),.light,.mid,-2)
        case "Clock":
            field(0x242529,0x060609)
            fill(dot(50,50,44),col(0xfdfdfd))
            for i in 0..<60 {
                let major = i % 5 == 0
                ray(D(i)*6,major ? 34 : 38,41,major ? black : col(0x949498),major ? 2.6 : 1)
            }
            ray(290.5,-3,23,black,5)
            ray(246,-3,34,black,3.4)
            fill(dot(50,50,4),black)
            ray(42,-9,38,col(0xfa761a),1.6)
            fill(dot(50,50,2.5),col(0xfa761a))
        case "Weather":
            field(0x1272ed,0x69d3ff)
            glow(sq,[col(0xbfecff,0.46),white.a(0)],32,38,42)
            grad(dot(36,37,21),[col(0xffed55),col(0xffb516)],35,16,35,58)
            paper(path("M 33 76 C 10 76 10 44 32 44 C 39 19 75 25 75 49 C 93 51 91 76 73 76 Z"))
        case "Notes":
            field(0xfffefb,0xf3f1ee)
            grad(box(0,0,100,29),[col(0xffd856),col(0xffba0b)],0,0,0,29)
            fill(box(0,29,100,2),col(0x99582a,0.14))
            for y: D in [45,62,79] { fill(box(13,y,74,2.2,1.1),col(0xcccbcb)) }
        case "Camera":
            field(0xf3f4f6,0xb9bbc2)
            let camera = path("M 21 29 L 32 29 L 37 21 Q 38 19 42 19 L 59 19 Q 63 19 64 21 L 69 29 L 79 29 Q 89 29 89 39 L 89 70 Q 89 80 79 80 L 21 80 Q 11 80 11 70 L 11 39 Q 11 29 21 29 Z")
            grad(camera,[col(0x393b43),col(0x121217)],0,20,0,80)
            stroke(dot(50,53,19),col(0xd0d3da),5)
            glow(dot(50,53,14),[col(0x434755),col(0x090911)],44,45,16)
            fill(dot(78,39,3.4),col(0xffda54))
        case "Mail":
            field(0x1069ed,0x4bc4ff)
            let envelope = box(12,22,76,56,9)
            paper(envelope)
            clip(envelope) {
                l("M 9 26 L 45 53 Q 50 57 55 53 L 91 26",col(0x2899f6),4.5)
            }
        case "Books":
            field(0xffad24,0xf66a08)
            for sign: D in [1,-1] {
                state {
                    g.translateBy(x:50,y:0)
                    g.scaleBy(x:sign,y:1)
                    paper(path("M 2 32 Q 15 21 34 24 Q 37 24 37 27 L 37 71 Q 37 74 34 74 Q 15 71 2 81 Z"))
                }
            }
        case "Music":
            field(0xff607b,0xeb204a)
            let note = path("M 55 19 Q 49 20 49 26 L 49 61 C 35 60 23 65 23 75 C 23 88 57 87 57 68 L 57 40 L 73 36 Q 78 35 78 30 L 78 20 Q 78 13 72 15 Z")
            paper(note)
        case "Maps":
            field(0xe7e5dc,0xe5e4df)
            f("M 0 0 L 55 0 L 38 34 L 0 44 Z",col(0x75db8a))
            f("M 83 0 L 100 0 L 100 100 L 50 100 Z",col(0x70caff))
            l("M 0 78 L 100 55 M 76 0 L 25 100 M 18 0 L 42 100",white,8)
            l("M -2 43 L 102 20",white,17)
            l("M -2 43 L 102 20",col(0xffc244),10)
            shade(ink.a(0.2),3,0,1) { fill(dot(51,55,27),white) }
            fill(dot(51,55,23),col(0x1678f4))
            tilt(51,55,19) { f("M 51 37 L 65 69 L 51 63 L 37 69 Z",white) }
        case "Photos":
            field(0xfffefa,0xf0f4f9)
            let frame = box(12,17,76,66,12)
            grad(frame,[col(0x4cb5fa),col(0xc1ebff)],50,17,50,71)
            clip(frame) {
                fill(dot(64,36,11),col(0xffdf50))
                f("M 6 74 L 34 40 L 78 86 L 6 86 Z",col(0x26b694))
                f("M 19 86 L 69 50 L 94 73 L 94 86 Z",col(0x8adb65))
            }
        case "Reminders":
            field(0xffffff,0xf2f4f9)
            for (i,c) in [0x2c9aff,0xffa614,0xfa474b].enumerated() {
                let y = 25+D(i)*25
                stroke(dot(23,y,8),col(c),2.3)
                fill(dot(23,y,4.7),col(c))
                fill(box(40,y-2.5,44,5,2.5),col(0xa7acb5))
            }
        default:
            field(0x606472,0x30333d)
            text(String(name.prefix(1)),50,50,50,white,.bold,.mid)
        }
    }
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
func device(_ mark:CGImage){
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
        for (i,name) in ["Calendar","Weather","Clock","Camera","Notes","Squirrel","Mail","Maps","Reminders","Music","Books","Photos"].enumerated(){
            let x=D(i%4)*89+31.5,y=D(i/4)*99+77
            masked(name == "Squirrel" ? mark : neighbor(name),x,y,60)
            shade(black.a(0.65),3.5,0,1){text(name,x+30,y+72,12,white,.medium,.mid,-0.15)}
        }
    }
}
func wallpaper(){
    let b=box(0,0,390,844)
    grad(b,[col(0x142944),col(0x25677a),col(0x2d6971)],220,0,140,334)
    glow(b,[col(0x7791bb,0.64),white.a(0)],0,136,267)
    let a=path("M -1 253 C 130 130 316 266 390 32 L 390 844 L -1 844 Z")
    grad(a,[col(0x78c7cd),col(0x3b858e),col(0x082f53)],337,115,348,291)
    let c=path("M -1 110 C 60 269 309 147 391 252 L 391 844 L -1 844 Z")
    grad(c,[col(0x619fa0),col(0x214355),col(0x131e3c)],20,164,79,353)
    let d=path("M -1 337 C 140 241 350 346 391 137 L 391 844 L -1 844 Z")
    grad(d,[col(0x7baab7),col(0x134c63),col(0x081d32)],340,207,383,363)
    fill(b,ink.a(0.13))
}
