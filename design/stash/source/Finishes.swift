import AppKit

// All of the lighting is tied to the paper planes. The mask and its
// highlights belong to the presentation boards, never to the masters.
func wash(_ v:V,_ colors:[Int],_ x:D,_ y:D,_ xx:D,_ yy:D,_ pos:[D]?=nil) {
    vector?.gradient(v,colors,x,y,xx,yy,pos)
    grad(v,colors.map{col($0)},x,y,xx,yy,pos)
}
func field(_ colors:[Int],_ glowAmount:D=0.09) {
    wash(sq,colors,28,0,69,102)
    vector?.atmosphere(glowAmount)
    glow(sq,[white.a(glowAmount),white.a(0)],15,0,79)
}
func bevel(_ v:V,_ bright:D=0.6,_ w:D=0.55){
    vector?.edge(v,bright,w)
    clip(v){
        let b=v.boundingBoxOfPath
        let str=v.copy(strokingWithWidth:w,lineCap:.round,lineJoin:.round,miterLimit:1)
        grad(str,[white.a(bright),white.a(0.04),black.a(0.09)],b.midX-5,b.minY,b.midX+2,b.maxY)
    }
}
func cast(_ v:V,_ color:Int,_ h:D=1,_ amount:D=1) {
    vector?.shadow(v,color,h,amount)
    let k=col(color)
    shade(k.a(0.25*amount),4.3*h,0.18*h,2.45*h){fill(v,k)}
    shade(k.a(0.21*amount),1.13*h,0,0.63*h){fill(v,k)}
}
func paper(_ v:V,_ color:Int=0x130b26,_ bottom:Int=0xcdd9f6,_ h:D=1) {
    let b=v.boundingBoxOfPath
    cast(v,color,h)
    wash(v,[0xffffff,0xf9fbff,bottom],b.midX,b.minY,b.midX+4,b.maxY,[0,0.48,1])
    bevel(v)
}
let jet=[0x232639,0x111321,0x090a13]
let poppy=[0xff9056,0xff5824,0xee300e]
let lemon=[0xffed86,0xffd441,0xffb91b]
let pool=[0x508aff,0x2b43eb,0x2025ba]
let pine=[0x007267,0x00493f,0x00322e]
let almond=[0xfffbf2,0xfff3de,0xf2e2cd]
let midnight=[0x32375a,0x171c38,0x0d1028]

enum Look {case normal, dark, tinted, mono}
let initial=path("""
M 79.3 15.5 C 80.85 15.5 81.8 16.4 81.8 18
C 81.8 28.4 75.4 34.5 64 34.5 L 42.5 34.5
Q 40.25 34.5 42.26 35.505 L 70.4 49.575
C 78.6 53.675 82.4 58.05 82.4 66.05
C 82.4 78.05 74.4 85 60.5 85 L 20.1 85
C 18.55 85 17.6 84.1 17.6 82.5
C 17.6 72.1 24 66 35.4 66 L 57.5 66
Q 59.75 66 57.74 64.995 L 29.6 50.925
C 21.4 46.825 17.6 42.45 17.6 34.45
C 17.6 22.45 25.6 15.5 39.5 15.5 Z
""")
// Top & bottom folds begin on the horizontal return edges. Continue both
// planes past the silhouette, then trim them with the same continuous S.
let topS=path("M 0 0 L 100 0 L 100 34.5 L 42.5 34.5 C 30.5 34.5 20.5 36 12 48 L 0 48 Z")
let botS=rotated(topS,180,50,50.25)
let folds=path("M 56 34.5 L 75 15.5 L 100 15.5 L 100 34.5 Z M 44 66 L 25 85 L 0 85 L 0 66 Z")

func monogram(_ j:Int,_ look:Look = .normal) {
    let bg:[Int], light:[Int], under:[Int], main:[Int], back:[Int], shadow:Int
    switch look {
    case .normal:
        bg=jet; light=[0xffffff,0xf7faff,0xdce7ff]; under=[0xfafcff,0xe6eeff,0x9aaed7]
        main=[0xffef86,0xffd138,0xffb41a]; back=[0xfda718,0xf37000,0xc14a00];shadow=0x010113
    case .dark:
        bg=[0x282827,0x161616,0x0c0c0c]; light=[0x99cfff,0x5a88ff,0x536aff]; under=[0x779cff,0x445deb,0x2737aa]
        main=[0xfff28e,0xffd741,0xffb91c]; back=[0xfdae22,0xfd8511,0xc64c00];shadow=0
    case .tinted:
        bg=[0x263637,0x162324,0x10191b];light=[0xdefff3,0xb7ffe7,0x8de8cd];under=[0xb6ffe8,0x85dfc4,0x45a994]
        main=[0x80dfc5,0x65c4ae,0x44a490];back=[0x52ab93,0x367d6f,0x235949];shadow=0
    case .mono:
        fill(sq,panel);fill(initial,graphite);return
    }
    field(bg,0.048)
    cast(initial,shadow,1.12)
    clip(initial) {
        switch j {
        case 0:
            wash(sq,under,50,22,52,79)
            wash(folds,main,50,16,50,85)
        case 1:
            wash(sq,[back[2],main[2],main[1],main[0],main[2],back[1]],20,35,80,65,[0,0.19,0.53,0.68,0.87,1])
            wash(topS,light,42,16,47,41)
            wash(botS,light,56,64,60,86)
        case 2:
            wash(sq,[under[2],under[1],light[0],light[0],under[1],under[2]],19,35,81,65,[0,0.17,0.38,0.5,0.77,1])
            wash(topS,light,42,16,47,39)
            wash(botS,main,39,65,43,85)
        case 3:
            wash(sq,[under[2],under[1],light[0],under[0],under[1],under[2]],16,39,84,62)
            wash(topS,light,41,16,45,37)
            let corner=path("M 57.5 66 L 84 52.75 L 88 91 L 12 91 L 12 66 Z")
            wash(corner,back,64,66,83,59)
            wash(box(10,66,80,22),main,46,65,49,86)
        default:
            wash(sq,[under[2],under[0],light[0],under[1],under[2]],26,38,74,62)
            wash(topS,main,39,11,47,38)
            wash(botS,light,56,64,60,86)
        }
    }
    bevel(initial,0.52,0.66)
}

func slotArt(_ j:Int) {
    field(j==3 ? [0xffa34d,0xff6b28,0xf94a13]:lemon)
    let pocket=path("M 23 49 L 23 56 Q 23 62 29 62 L 71 62 Q 77 62 77 56 L 77 49 C 84 49 89 55.2 89 63 C 89 72.2 82 78 72 78 L 28 78 C 18 78 11 72.2 11 63 C 11 55.2 16 49 23 49 Z")
    let cub=rotated(box(29,16,41,44,9),-22,49.5,38)
    let diamond=rotated(box(30,17,40,40,9),45,50,37)
    let floor=box(12,47,76,28,14)
    if j==1 || j==3 {
        let slab=rotated(box(28,16,44,54,9),j==1 ? -21:23,50,43)
        cast(floor,0x883202,0.6,0.5)
        wash(floor,midnight,54,48,53,76)
        let slit=box(19,52,62,10,5)
        wash(slit,[0x06051b,0x20213a],50,52,50,62)
        clip(box(0,0,100,62)) {
            paper(slab,0x481100,0xb2c6e4,0.78)
        }
        grad(box(24,62,52,0.36),[white.a(0),white.a(0.27),white.a(0)],24,62,76,62)
    } else {
        let tile = j==0 ? cub:diamond
        cast(pocket,0x962500,0.73,0.86)
        wash(pocket,midnight,44,52,52,79)
        bevel(pocket)
        clip(box(0,0,100,57)) {
            cast(tile,0xab4005,0.9)
            wash(tile,j==0 ? midnight:pool,45,13,58,58)
            bevel(tile)
        }
    }
}
func drawers(_ j:Int) {
    field(j==1 ? jet:pool)
    let opening=path("M 16 18.5 Q 16 16 18.5 16 L 32 16 C 38 16 36 26.5 45 26.5 L 55 26.5 C 64 26.5 62 16 68 16 L 81.5 16 Q 84 16 84 18.5 L 84 27 C 84 40 77 47 64 47 L 36 47 C 23 47 16 40 16 27 Z")
    let a=j==3 ? rotated(opening,180,50,31.5):opening
    let b=offset(opening,0,37)
    cast(a,0x030637)
    wash(a,j==0 ? [0xcaf9ff,0x95dbff,0x62b0ff] : (j==1 ? poppy:lemon),44,15,50,48)
    bevel(a)
    paper(b,0x0c1748)
    if j==2 {
        clip(a){
            wash(box(13,15,77,20),[0xfff198,0xffd42f],50,15,50,35)
        }
    }
}
let bowl=path("M 14 51.5 Q 14 49 16.5 49 L 83.5 49 Q 86 49 86 51.5 L 86 56 C 86 73.6 76.6 83 59 83 L 41 83 C 23.4 83 14 73.6 14 56 Z")
let cover=rotated(path("M 14 35 C 14 24.5 19.5 19 30 19 L 81 19 Q 84 19 84 22 L 84 30 Q 84 38 76 38 L 17 38 Q 14 38 14 35 Z"),-20,49,28.5)
func hinge(_ j:Int){
    field([pine,jet,[0x6349ec,0x4822c4,0x2e1396],pine][j])
    let k = j==0 || j==3 ? 0x002a28 : 0x130828
    let item=box(49,35,30,33,7)
    let slab=j==3 ? offset(cover,0,-2):cover
    if j != 3 {
        cast(item,k,0.76)
        wash(item,[0xffed87,0xffc529,0xf4910d],58,35,60,50)
        bevel(item)
    }
    cast(slab,k,0.9)
    wash(slab,[[0xdaffcb,0x8bf5c1,0x3ebd93],poppy,[0xfff2ff,0xe1ccee,0xc4b3ff],[0xcaffcb,0x99f4c5,0x53d998]][j],41,14,49,41)
    bevel(slab)
    paper(j==3 ? cut(bowl,offset(pull,0,1.5)):bowl,k,j==0 ? 0xd2f0e9:0xcad7f0)
}
let pouch=path("M 16 38 C 16 35 17.8 34 20.2 35.6 L 41 49.46667 C 47 53.46667 53 53.46667 59 49.46667 L 79.8 35.6 C 82.2 34 84 35 84 38 L 84 59 C 84 74 75 83 60 83 L 40 83 C 25 83 16 74 16 59 Z")
func cache(_ j:Int) {
    field([almond,poppy,almond,jet][j])
    let obj=rotated(box(28,17,43,48,8.5),-24,49.5,41)
    let k=[0x743100,0x7e0803,0x862502,0x060421][j]
    cast(obj,k,0.8,0.78)
    wash(obj,[poppy,lemon,midnight,[0x64fff2,0x00e4c5,0x00af9a]][j],43,16,54,54)
    bevel(obj)
    let v=j==2 ? throat:pouch
    if j==1 || j==3 {paper(v,k,0xdadcef)} else {
        cast(v,k,0.81,0.88)
        wash(v,j==2 ? poppy:midnight,43,40,55,83)
        bevel(v)
    }
}
func proof(_ row:Int,_ j:Int,_ scale:D=6) -> CGImage {
    paint(100,100,scale) {
        switch row {
        case 0:monogram(j)
        case 1:slotArt(j)
        case 2:drawers(j)
        case 3:hinge(j)
        default:cache(j)
        }
    }
}
func lightBoard(){
    save("process/03-finishes",paint(1490,1440) {
        fill(box(0,0,1490,1440),panel)
        text("Stash",56,60,41,graphite,.bold,.left,-1.6)
        text("Color & depth    /    208 + 60 px",1434,60,22,graphite,.medium,.right,-0.35)
        for row in 0...4 {
            let y:D=146+D(row)*257
            fill(box(56,y-25,1378,1),graphite.a(0.14))
            for j in 0...3 {
                let x:D=64+D(j)*352
                let im=proof(row,j)
                masked(im,x,y,208);masked(im,x+232,y+148,60)
                text("\(["A","B","C","D","E"][row])\(j+1)",x+232,y+19,18,graphite,.medium,.left,0,true)
            }
        }
    })
}
