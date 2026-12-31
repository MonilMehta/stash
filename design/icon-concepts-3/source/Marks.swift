import AppKit

let ids=["A","B","C","D","E"]
let names=["Slip","Sleeve","Spot","Loop","Print"]
enum Mode {case day,night,tint}

let cap = path("""
M 17.8 41.5
C 16.5 41.5 15.5 40.5 15.5 39.2
L 15.5 36.5 C 15.5 25.1 21.6 19 33 19
L 82.2 19 C 83.5 19 84.5 20 84.5 21.3
L 84.5 24 C 84.5 35.4 78.4 41.5 67 41.5
L 62 41.5 L 62 53.15 Q 62 55 60.35 55.825
L 41.4 65.3 Q 38 67 38 63.2 L 38 41.5 Z
""")
// The two 2:1 cuts are six units apart vertically.
let flap = path("""
M 26.6 78.7 L 72.6 55.7 Q 76 54 76 57.8
L 76 59 C 76 74.2 67.5 82 53 82
L 27.4 82 C 25 82 24.45 79.775 26.6 78.7 Z
""")
func rim(_ v:V,_ opacity:D=0.55,_ weight:D=0.52) {
    clip(v) {
        let strip=v.copy(strokingWithWidth:weight,lineCap:.round,lineJoin:.round,miterLimit:1)
        let b=v.boundingBoxOfPath
        grad(strip,[white.a(opacity),white.a(0),ink.a(0.11)],b.minX,b.minY,b.midX,b.maxY)
    }
}
func lift(_ path:V,_ color:C,_ scale:D=1) {
    shade(color.a(0.21),5*scale,0.15*scale,2.6*scale){fill(path,color)}
    shade(color.a(0.18),1.2*scale,0,0.64*scale){fill(path,color)}
}
func slip(_ mode:Mode) {
    let bg:[C], card:[C], corner:[C], shadeColor:C
    switch mode {
    case .day:
        bg=[col(0x466aff),col(0x253eea),col(0x1b24bc)]
        card=[white,col(0xf8fbff),col(0xd5e3ff)]
        corner=[col(0xfff09b),col(0xffda4c),col(0xffbd29)]
        shadeColor=col(0x080763)
    case .night:
        bg=[col(0x292b39),col(0x191a23),col(0x101017)]
        card=[col(0xa3beff),col(0x738bff),col(0x4d62f5)]
        corner=[col(0xffef90),col(0xffdb50),col(0xffbd29)]
        shadeColor=black
    case .tint:
        bg=[col(0x28363a),col(0x1c272c),col(0x11181d)]
        card=[col(0xcaffee),col(0x9ef4da),col(0x7fd8bd)]
        corner=[col(0x99f5df),col(0x65ceaf),col(0x49ab94)]
        shadeColor=black
    }
    grad(sq,bg,28,-3,68,105)
    glow(sq,[white.a(mode == .day ? 0.08:0.02),white.a(0)],19,3,68)
    lift(cap,shadeColor)
    grad(cap,card,48,19,54,63,[0,0.51,1])
    rim(cap)
    lift(flap,shadeColor)
    grad(flap,corner,54,63,63,83)
    rim(flap,0.86,0.72)
}
func sleeve(){
    grad(sq,[col(0x252b47),col(0x11142a),col(0x0a0b18)],17,0,84,99)
    let pocket=path("""
    M 18 36.5 L 82 52.5 Q 85 53.25 85 56.5 L 85 61
    C 85 75 77 82 64 82 L 36 82 C 23 82 15 75 15 61
    L 15 39 Q 15 35.75 18 36.5 Z
    """)
    tilt(50,50,-14.03624) {
        let page=box(24,17.5,56,45,10)
        lift(page,black)
        grad(page,[col(0xffef9b),col(0xffd647),col(0xffb515)],37,16,43,51)
        rim(page,0.84,0.63)
    }
    lift(pocket,black,0.9)
    grad(pocket,[white,col(0xf7faff),col(0xc3d2ed)],56,43,46,84)
    rim(pocket)
    let pull=box(39,59,22,6.5,3.25)
    fill(pull,col(0x12152c))
    grad(pull,[col(0x070811),col(0x252946)],50,59,50,66)
}
func spot(){
    grad(sq,[col(0xffed88),col(0xffd748),col(0xffba24)],20,0,78,104)
    // A circular relief around the marker keeps a five-unit channel of butter.
    let mount=path("""
    M 17.8 81.2 L 34.1 64.9 Q 35.1 63.9 36.8 63.945
    C 52.1 64.97 64.97 52.1 63.945 36.8
    Q 63.9 35.1 64.9 34.1 L 81.2 17.8
    C 82.85 16.15 85 16.7 85 19.6
    L 85 56 C 85 74.6 74.6 85 56 85 L 19.6 85
    C 16.7 85 16.15 82.85 17.8 81.2 Z
    """)
    lift(mount,col(0x90460b),0.95)
    grad(mount,[col(0x2d3455),col(0x121734),col(0x0c1025)],56,55,80,82)
    rim(mount,0.46)
    let marker=dot(38.5,38.5,20.5)
    lift(marker,col(0xa84b01),0.76)
    grad(marker,[col(0x5175ff),blue,col(0x1820ad)],32,18,47,60)
    rim(marker)
}
func loop(){
    grad(sq,[col(0x087462),col(0x00493f),col(0x003532)],0,0,80,99)
    let stem=path("""
    M 25 35 C 25 21.5 32.2 14 45 14 Q 47 14 47 16 L 47 54
    Q 47 62 55 62 L 79 62 L 57 84 L 53 84
    C 34.4 84 25 74.2 25 56 Z
    """)
    let band=path("""
    M 16 52 Q 14 52 14 50 C 14 38 21 31 33 31
    L 79 31 Q 81 31 81 33 C 81 45.5 74 52 62 52 Z
    """)
    let end=path("M 55 84 L 77.5 61.5 C 79.5 59.5 81 60.25 81 63 C 81 76.7 73.25 84 60 84 Z")
    lift(stem,col(0x002e21))
    grad(stem,[col(0xe0ffaf),col(0xb6f693),col(0x73dc7a),col(0x9ded93)],38,14,38,83,[0,0.2,0.53,1])
    grad(stem,[col(0x005b30,0),col(0x005b30,0.66)],42,60,64,79)
    rim(stem)
    lift(end,col(0x034331),0.5)
    grad(end,[white,col(0xc0f6d2)],64,71,70,85)
    rim(end)
    lift(band,col(0x003523),0.84)
    grad(band,[white,col(0xe2fce8)],45,31,48,53)
    let crease=path("M 25 52 L 47 31 L 47 52 Z")
    grad(crease,[col(0x42ae67),col(0x91ea87)],33,39,48,56)
    rim(band)
}
func printMark() {
    grad(sq,[col(0xfffcf2),col(0xfff4e1),col(0xf3e3cc)],23,0,82,98)
    let mount=path("""
    M 38.8 78.3 L 80.3 36.8 Q 84 33.1 84 38.3 L 84 62
    C 84 75.4 76.4 82 64 82 L 40.3 82 Q 35.1 82 38.8 78.3 Z
    """)
    tilt(50,50,-11) {
        let photo=box(20,18,57,59,10)
        lift(photo,col(0x734824),0.93)
        grad(photo,[col(0x28315a),col(0x0f1231),col(0x080920)],40,18,58,66)
        let sun=dot(39,36.5,10.2)
        grad(sun,[col(0xffea75),col(0xffbb24)],39,27,44,48)
        clip(photo){
            grad(path("M 16 66 L 80 29 L 80 82 L 16 82 Z"),[col(0x89abff),col(0x455bec)],39,45,55,72)
        }
        rim(photo,0.35)
    }
    lift(mount,col(0x57160d),0.80)
    grad(mount,[col(0xff925e),col(0xff5426),col(0xf8301a)],62,53,79,81)
    rim(mount,0.76,0.65)
}
func artwork(_ id:String,_ mode:Mode = .day)->CGImage {
    let large=paint(100,100,30.72) {
        switch id {
        case "A":slip(mode)
        case "B":sleeve()
        case "C":spot()
        case "D":loop()
        default:printMark()
        }
    }
    return paint(1024,1024){image(large,0,0,1024,1024)}
}
