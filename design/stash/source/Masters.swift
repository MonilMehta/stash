import AppKit

let chosen=[0,0,0,0,2]
let letters=["A","B","C","D","E"]
let titles=["Fold","Slot","Drawers","Hinge","Sleeve"]

// A. A continuous silhouette with a turn at each end of the diagonal.
// The inner terminals and both sides of the center band share a 1:2 slope.
let ribbon=path("""
M 79.1 15.25
C 80.8 15.25 81.75 16.2 81.75 17.9
C 81.75 28.5 75.4 34.25 64 34.25
L 42.25 34.25
C 40.4 34.25 40.1 35.4 41.7 36.2
L 70.5 50.6
C 78.7 54.7 82.25 59.3 82.25 66.5
C 82.25 78.25 74.3 85 60.35 85
L 20 85
C 18.3 85 17.35 84.05 17.35 82.35
C 17.35 71.75 23.7 66 35.1 66
L 57.75 66
C 59.6 66 59.9 64.85 58.3 64.05
L 29.5 49.65
C 21.3 45.55 17.75 40.95 17.75 33.75
C 17.75 22 25.7 15.25 39.65 15.25
Z
""")
let leading=path("M 14 46 C 22.5 36 30.25 34.25 42.25 34.25 L 86 34.25 L 86 12 L 14 12 Z")
let crease=path("M 57.75 66 L 83.75 53 L 86 87 L 11 87 L 11 66 Z")
let lip=box(13,66,74,22)
struct Swatch {
    let bg:[Int], face:[Int], fold:[Int], back:[Int], tab:[Int]
}
let regularInk=Swatch(
    bg:[0x262a40,0x111425,0x0a0b15],
    face:[0xffffff,0xfafcff,0xe3ebff],
    fold:[0x9db3df,0xe7efff,0xffffff,0xf4f7ff,0xd3dff9,0xa0b4dd],
    back:[0xffac17,0xfe8110,0xd54a00],
    tab:[0xffef88,0xffd53e,0xffb924])
let inkDark=Swatch(
    bg:[0x2a2a2d,0x19191c,0x0e0e0f],
    face:[0xa7caff,0x8faaff,0x6d86fc],
    fold:[0x313c93,0x708afb,0xaecaff,0x8caaff,0x6687fe,0x3548a2],
    back:[0xffae17,0xf77809,0xc94700],
    tab:[0xffed7e,0xffd234,0xffae10])
let mintInk=Swatch(
    bg:[0x233737,0x162425,0x0e171a],
    face:[0xe2fff3,0xbdffeb,0xa0eed5],
    fold:[0x39796e,0x94ecd1,0xc9ffed,0xb6f8e0,0x93e0ca,0x529b8b],
    back:[0x54ac95,0x317a6e,0x23574f],
    tab:[0x85e3c9,0x65d1b7,0x4cb298])
func foldArt(_ sample:Int,_ colors:Swatch=regularInk) {
    field(colors.bg,0.042)
    cast(ribbon,0x010112,1.1,1.1)
    vector?.open(ribbon)
    clip(ribbon){
        wash(sq,colors.fold,17.7,36,83,64,[0,0.18,0.37,0.57,0.81,1])
        wash(leading,colors.face,45,15.5,47.5,40,[0,0.46,1])
        if sample==0 {
            wash(crease,colors.back,66,67,82,59)
            wash(lip,colors.tab,43,66,46,86,[0,0.55,1])
        } else if sample==1 {
            let sweep=path("M 12 66 L 57.75 66 C 69.75 66 77.5 64.25 86 54.25 L 86 88 L 12 88 Z")
            wash(sweep,colors.tab,43,63,46,86)
            wash(crease,colors.back,68,66,82,60)
            wash(sweep,colors.tab,43,66,46,86)
        } else {
            wash(crease,colors.back,64,65,82,58)
            wash(lip,colors.tab,43,66,46,86)
            wash(path("M 17 46 L 42.25 34.25 L 17 34.25 Z"),colors.face,22,33,25,46)
        }
    }
    vector?.close()
    bevel(ribbon,0.58,0.63)
}

// B. The lower edge of the inserted tile is parallel to the slot.
// Radius relief at the entrance keeps the two sides from pinching at 60 px.
let socket=path("""
M 23.75 51.25 L 23.75 55.75
C 23.75 60.6 26.4 63.25 31.25 63.25
L 68.75 63.25
C 73.6 63.25 76.25 60.6 76.25 55.75
L 76.25 51.25
C 76.25 48.55 77.8 47.65 80.2 48.85
C 85.8 51.65 89 57.25 89 63.25
C 89 73.35 82.25 80 71.25 80
L 28.75 80
C 17.75 80 11 73.35 11 63.25
C 11 57.25 14.2 51.65 19.8 48.85
C 22.2 47.65 23.75 48.55 23.75 51.25 Z
""")
let block=path("""
M 41 18 C 47 12 53 12 59 18
L 70.5 29.5 C 76.5 35.5 76.5 41.5 70.5 47.5
L 62 56 C 60.5 57.5 59.5 58 57 58
L 43 58 C 40.5 58 39.5 57.5 38 56
L 29.5 47.5 C 23.5 41.5 23.5 35.5 29.5 29.5 Z
""")
let leaning=path("""
M 25.75 36 C 23.25 29.75 25.5 24.6 31.75 22.1
L 51.75 14.1 C 58 11.6 63.15 13.85 65.65 20.1
L 73.25 39.1 C 75.75 45.35 73.5 50.5 67.25 53
L 56.75 57.2 Q 54.75 58 52.25 58 L 37.9 58
Q 34.55 58 33.3 54.875 Z
""")
func socketArt(_ sample:Int) {
    field([0xffeb85,0xffd847,0xffb927],0.1)
    let cap=sample==1 ? leaning:block
    cast(socket,0x97450a,0.84,0.86)
    wash(socket,[0x343956,0x181d38,0x10132c],43,49,49,79)
    bevel(socket,0.48)
    cast(cap,0xb9520a,0.75,0.87)
    wash(cap,sample==2 ? midnight:[0x567aff,0x2c40ef,0x1a26b8],43,14,53,59)
    bevel(cap,0.7)
}

// C. The cut in each drawer is a single pair of continuously turning curves.
let drawer=path("""
M 16 18.75 Q 16 16 18.75 16 L 32 16
C 38.7 16 36.1 27 45.5 27
L 54.5 27 C 63.9 27 61.3 16 68 16
L 81.25 16 Q 84 16 84 18.75
L 84 26.75 C 84 39.75 76.75 47 63.75 47
L 36.25 47 C 23.25 47 16 39.75 16 26.75 Z
""")
let crescent=path("""
M 16 18.75 Q 16 16 18.75 16 L 33.5 16
C 38 16 36.75 28 50 28
C 63.25 28 62 16 66.5 16
L 81.25 16 Q 84 16 84 18.75
L 84 26.75 C 84 39.75 76.75 47 63.75 47
L 36.25 47 C 23.25 47 16 39.75 16 26.75 Z
""")
let inset=path("""
M 16 18.75 Q 16 16 18.75 16 L 44 16
C 50 16 48.5 24.5 56 24.5 L 81.25 24.5
Q 84 24.5 84 27.25 C 84 40.25 76.75 47 63.75 47
L 36.25 47 C 23.25 47 16 39.75 16 26.75 Z
""")
func drawerArt(_ sample:Int) {
    field([0x4267ff,0x263fef,0x1d25bf],0.13)
    let top=[drawer,crescent,inset][sample]
    let bottom=offset(top,0,37)
    cast(top,0x050553,0.95,1.05)
    wash(top,[0xe0ffff,0x9be9ff,0x6bc5ff],43,16,48,47)
    bevel(top,0.82)
    paper(bottom,0x03084f,0xd2ddff)
}

// D. Open around an off-center hinge with the insert behind the lid.
let lid=rotated(path("""
M 13.25 35 C 13.25 24.4 19.15 18.5 29.75 18.5
L 81.75 18.5 Q 84.5 18.5 84.5 21.25 L 84.5 29
C 84.5 35 81.5 38 75.5 38 L 16.25 38 Q 13.25 38 13.25 35 Z
"""),-20,49,28.5)
func hingeArt(_ sample:Int) {
    field(sample==2 ? [0x7255f5,0x4629c7,0x2b1295]:[0x087866,0x004d47,0x003531],0.085)
    let k=sample==2 ? 0x1c063f:0x002421
    let item=box(48,34,30,33,7)
    let slab=offset(lid,0,sample==1 ? -2.75:2)
    cast(item,k,0.72)
    wash(item,[0xffec89,0xffca2e,0xffa014],60,34,62,49)
    bevel(item)
    cast(slab,k,0.95)
    wash(slab,sample==2 ? [0xf6f1ff,0xe2d5ff,0xb6a6ff]:[0xe0ffd3,0x96fac9,0x4cd3a8],42,14,50,44)
    bevel(slab,0.8)
    paper(bowl,k,sample==2 ? 0xd9d0ff:0xd6f5ec)
}

// E. The far wall continues under the front, so the interior remains
// continuous across the full width of the exposed paper.
let angledSlot=path("""
M 14 43 Q 14 40 17 40 L 30 40
C 35 40 34 53 43 53 L 56 53
C 65 53 64 40 69 40 L 83 40 Q 86 40 86 43
L 86 58 C 86 74 77 83 61 83
L 39 83 C 23 83 14 74 14 58 Z
""")
let sSlot=path("""
M 14 39 Q 14 36 17 36 L 35 36
C 45 36 44 49 54 49 L 83 49 Q 86 49 86 52
L 86 58 C 86 74 77 83 61 83 L 39 83 C 23 83 14 74 14 58 Z
""")
let slantSlot=path("""
M 14 40.5 Q 14 37.5 17 37.5 L 28 37.5
C 32 37.5 34 39 37 42 L 43 48
C 46 51 48 52.5 52 52.5 L 83 52.5 Q 86 52.5 86 55.5
L 86 58 C 86 74 77 83 61 83 L 39 83 C 23 83 14 74 14 58 Z
""")
func sleeveArt(_ sample:Int) {
    field(almond,0.26)
    let paper=rotated(box(24,17,51,52,10),sample==0 ? -19:-16,49.5,43)
    let front=[angledSlot,sSlot,slantSlot][sample]
    cast(paper,0x764315,0.95,0.78)
    wash(paper,[0x31375c,0x181c38,0x0b0e26],42,16,49,54)
    bevel(paper)
    cast(front,0x892303,0.9,0.88)
    wash(front,[0xff9864,0xff5b2b,0xf23312],43,39,53,83)
    bevel(front,0.8)
}

func finish(_ i:Int,_ j:Int) {
    switch i {
    case 0:foldArt(j)
    case 1:socketArt(j)
    case 2:drawerArt(j)
    case 3:hingeArt(j)
    default:sleeveArt(j)
    }
}
func polishBoard(){
    save("process/04-details",paint(1338,1630){
        fill(box(0,0,1338,1630),panel)
        text("Stash",56,60,41,graphite,.bold,.left,-1.6)
        text("Details    /    240 + 60 px",1280,60,22,graphite,.medium,.right,-0.35)
        for i in 0...4 {
            let y=D(i)*296+144
            fill(box(56,y-26,1226,1),graphite.a(0.16))
            for j in 0...2 {
                let x=D(j)*418+80
                let im=paint(100,100,9.6){finish(i,j)}
                masked(im,x,y,240)
                masked(im,x+265,y+180,60)
                text("\(letters[i])\(j+1)",x+265,y+16,18,graphite,.medium,.left,0,true)
            }
        }
    })
}
