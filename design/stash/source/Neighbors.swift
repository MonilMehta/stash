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
        case "Calculator":
            field(0x43444b,0x151619)
            for x: D in [31,69] {
                for y: D in [31,69] {
                    fill(dot(x,y,16),x == 69 && y == 69 ? col(0xff9f0a) : white.a(0.21))
                }
            }
            l("M 23 31 L 39 31 M 31 23 L 31 39 M 61 31 L 77 31 M 25 63 L 37 75 M 25 75 L 37 63 M 62 65 L 76 65 M 62 73 L 76 73",white,3.8)
        case "Books":
            field(0xffad24,0xf66a08)
            for sign: D in [1,-1] {
                state {
                    g.translateBy(x:50,y:0)
                    g.scaleBy(x:sign,y:1)
                    paper(path("M 2 32 Q 15 21 34 24 Q 37 24 37 27 L 37 71 Q 37 74 34 74 Q 15 71 2 81 Z"))
                }
            }
        case "Files":
            field(0xffffff,0xe9eff6)
            f("M 11 33 Q 11 22 21 22 L 36 22 Q 40 22 43 25 L 49 31 L 79 31 Q 88 31 88 40 L 88 67 L 11 67 Z",col(0x1267d4))
            fill(box(17,35,66,36,5),white)
            grad(box(10,40,80,40,8),[col(0x69dcff),col(0x1390f7)],50,40,50,80)
        case "Compass":
            field(0x353840,0x131416)
            for i in 0..<36 {
                ray(D(i)*10,i%3 == 0 ? 33 : 38,41,white.a(i%3 == 0 ? 1 : 0.53),2)
            }
            tilt(50,50,28) {
                f("M 50 13 L 39 50 L 61 50 Z",col(0xff493f))
                f("M 50 87 L 39 50 L 61 50 Z",white)
                fill(dot(50,50,4.6),col(0x303036))
            }
        case "Music":
            field(0xff607b,0xeb204a)
            let note = path("M 55 19 Q 49 20 49 26 L 49 61 C 35 60 23 65 23 75 C 23 88 57 87 57 68 L 57 40 L 73 36 Q 78 35 78 30 L 78 20 Q 78 13 72 15 Z")
            paper(note)
        case "Voice":
            field(0x2e2e32,0x08080a)
            let heights: [D] = [12,24,37,19,45,68,50,25,42,24,14]
            for (i,h) in heights.enumerated() {
                fill(box(12+D(i)*7.2,50-h/2,4,h,2),i < 5 ? white : col(0xff4439))
            }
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
        case "News":
            field(0xff6868,0xe11b31)
            fill(box(25,32,61,47,6),white.a(0.54))
            paper(box(14,20,64,59,6))
            fill(box(22,29,48,7,2),col(0xeb283e))
            fill(box(22,44,20,25,2),col(0xf55c61))
            for y: D in [44,54,64] { fill(box(48,y,22,4,2),col(0xed5764)) }
        case "Fitness":
            field(0x25292e,0x090a0d)
            stroke(dot(50,50,31),col(0x454735),14)
            let arc = CGMutablePath()
            arc.addArc(center:pt(50,50),radius:31,startAngle:-D.pi/2,endAngle:D.pi*1.24,clockwise:false)
            stroke(arc,col(0xb6f24c),14)
            l("M 33 52 L 41 52 L 46 39 L 53 61 L 59 48 L 67 48",white,4)
        case "Podcasts":
            field(0xc361ff,0x7426d9)
            fill(box(42,18,16,42,8),white)
            l("M 31 44 L 31 49 C 31 74 69 74 69 49 L 69 44 M 50 68 L 50 81 M 40 81 L 60 81",white,5.5)
            for sign: D in [1,-1] {
                state {
                    g.translateBy(x:50,y:0)
                    g.scaleBy(x:sign,y:1)
                    l("M 26 21 Q 36 31 35 45",white.a(0.8),4)
                }
            }
        case "Stocks":
            field(0x2a303a,0x08090f)
            for x: D in [20,40,60,80] { fill(box(x,0,1.5,100),white.a(0.15)) }
            grad(path("M -2 78 L 21 55 L 33 63 L 53 29 L 72 42 L 102 11 L 102 100 L -2 100 Z"),[col(0x2087ff,0.8),col(0x1871ff,0.04)],50,16,50,96)
            l("M -2 78 L 21 55 L 33 63 L 53 29 L 72 42 L 102 11",white,4)
            fill(dot(72,42,6),col(0x3ea0ff))
            stroke(dot(72,42,6),white,2.5)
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
        case "Phone":
            field(0x63e977,0x0bb84f)
            paper(path("M 19 24 C 27 16 33 14 38 22 L 45 35 Q 48 40 43 44 L 38 48 C 42 55 46 59 53 63 L 58 57 Q 62 53 67 56 L 80 64 C 88 69 83 76 76 82 C 61 94 6 39 19 24 Z"))
        case "Browser":
            field(0x55d0ff,0x1668eb)
            stroke(dot(50,50,34),white,4.5)
            stroke(V(ellipseIn:rect(35,16,30,68),transform:nil),white,3.5)
            l("M 19 39 L 81 39 M 19 61 L 81 61",white,3.5)
        case "Messages":
            field(0x7fe655,0x1abc56)
            paper(path("M 50 17 C 73 17 89 30 89 48 C 89 66 72 79 50 79 L 40 78 Q 32 85 19 86 Q 25 79 25 72 C 15 65 11 58 11 48 C 11 31 28 17 50 17 Z"))
            for x: D in [35,50,65] { fill(dot(x,48,4.7),col(0x43cb5a)) }
        case "Settings":
            field(0xe1e3e7,0x959ba5)
            let cog = col(0x454953)
            for i in 0..<12 { ray(D(i)*30,25,39,cog,10) }
            fill(cut(dot(50,50,31),dot(50,50,20)),cog)
            stroke(dot(50,50,13),cog,6)
        default:
            field(0x606472,0x30333d)
            text(String(name.prefix(1)),50,50,50,white,.bold,.mid)
        }
    }
}
