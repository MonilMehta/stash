import AppKit

let band=path("""
M 79 15 Q 82 15 82 18 L 82 21 Q 82 33 70 33 L 41 33
C 37 33 37 36 40 37 L 67 46 C 78.4 49.8 82 55.5 82 65
C 82 77.4 74 85 60 85 L 21 85 Q 18 85 18 82 L 18 79
Q 18 67 30 67 L 59 67 C 63 67 63 64 60 63 L 33 54
C 21.6 50.2 18 44.5 18 35 C 18 22.6 26 15 40 15 Z
""")
let belt=path("""
M 79 15 Q 82 15 82 18 C 82 28 76 34 66 34 L 41 34
L 71 49 C 79 53 82 57 82 65 C 82 78 74 85 60 85 L 21 85
Q 18 85 18 82 C 18 72 24 66 34 66 L 59 66 L 29 51
C 21 47 18 43 18 35 C 18 22 26 15 40 15 Z
""")
let throat=path("""
M 14 44 Q 14 41 17 41 L 29 41 C 33 41 33 50 40 50
L 60 50 C 67 50 67 41 71 41 L 83 41 Q 86 41 86 44
L 86 58 Q 86 82 62 82 L 38 82 Q 14 82 14 58 Z
""")
let tub=path("M 15 51 Q 15 48 18 48 L 82 48 Q 85 48 85 51 L 85 59 C 85 74 77 82 62 82 L 38 82 C 23 82 15 74 15 59 Z")
let wing=path("M 16 41 C 16 28 23 21 36 21 L 81 21 Q 84 21 84 24 L 84 38 Q 84 41 81 41 Z")
let tray1=path("M 15 18 Q 15 15 18 15 L 34 15 C 39 15 38 25 45 25 L 55 25 C 62 25 61 15 66 15 L 82 15 Q 85 15 85 18 L 85 27 Q 85 47 65 47 L 35 47 Q 15 47 15 27 Z")
let tray2=path("M 16 19 Q 16 16 19 16 L 81 16 Q 84 16 84 19 L 84 29 Q 84 47 66 47 L 34 47 Q 16 47 16 29 Z")
let pull=box(39,60,22,7,3.5)
let skewcard=rotated(box(25,16,48,55,9),-22,49,43)
let thickcut=path("""
M 18 36 Q 18 33 21 35 L 42 49 Q 50 54.333 58 49 L 79 35 Q 82 33 82 36 L 82 61 Q 82 83 60 83 L 40 83 Q 18 83 18 61 Z
""")
let pocket=path("M 15 36 C 15 33 17 32 19.5 33 L 60 49.2 Q 72 54 85 44 L 85 59 Q 85 82 62 82 L 38 82 Q 15 82 15 59 Z")
func trial(_ row:Int,_ j:Int) -> CGImage {
  paint(100,100,5) {
    let night=col(0x15192b), orange=col(0xff521e), orange2=col(0xf53911), yellow=col(0xffc72c)
    let jade=col(0x00634f), mint=col(0xa7ffcc), blue=col(0x3044ed), ice=col(0xd2e1ff)
    switch row {
    case 0:
        fill(sq,night)
        switch j {
        case 0:
            fill(band,white)
            clip(band) {
                f("M 60 33 L 82 11 L 82 33 Z",yellow)
                f("M 18 85 L 36 67 L 18 67 Z",yellow)
            }
        case 1:
            fill(belt,white)
            clip(belt) { f("M 41 34 L 87 57 L 59 66 L 13 43 Z",yellow) }
        case 2:
            fill(band,white)
            clip(band) {
                f("M 41 33 L 82 33 L 82 15 L 40 15 Q 18 15 18 35 Q 18 45 25 50 Z",yellow)
            }
        case 3:
            let curl=path("M 18 39 Q 18 15 42 15 L 82 15 Q 82 34 63 34 L 41 34 L 62 46 L 32 46 Q 18 46 18 39 Z")
            fill(curl,white);fill(rotated(curl,180),yellow)
        default:
            fill(belt,white)
            clip(belt) {
                f("M 59 66 L 82 54 L 89 87 L 16 87 L 16 66 Z",yellow)
                f("M 59 66 L 82 54 L 82 61 Q 82 66 75 66 Z",orange)
            }
        }
    case 1:
        fill(sq,yellow)
        let v=rotated(box(27,16,49,45,9),-23,51,38)
        let slot=box(12,48,76,26,13)
        switch j {
        case 0:
            fill(slot,night)
            fill(box(20,53,60,13,6),yellow)
            clip(box(0,0,100,60)){fill(v,white)}
        case 1:
            fill(box(12,49,76,23,11.5),night)
            clip(box(0,0,100,60)){fill(v,white)}
        case 2:
            fill(box(11,49,78,28,14),night)
            fill(box(22,46,56,19,6),yellow)
            clip(box(0,0,100,59)){fill(v,night)}
        case 3:
            fill(box(12,50,76,29,14),night)
            fill(box(22,40,56,28,8),yellow)
            clip(box(0,0,100,62)){fill(rotated(box(30,18,40,40,8),45,50,38),night)}
        default:
            let sw=path("M 13 54 Q 13 51 16 51 L 84 51 Q 87 51 87 54 Q 87 81 60 81 L 40 81 Q 13 81 13 54 Z")
            fill(sw,night)
            fill(box(24,41,52,21,6),yellow)
            clip(box(0,0,100,56)){fill(v,white)}
        }
    case 2:
        fill(sq,blue)
        switch j {
        case 0:
            fill(tray1,ice); fill(offset(tray1,0,37),white)
        case 1:
            fill(cut(tray2,offset(pull,0,-34)),ice)
            fill(cut(offset(tray2,0,37),offset(pull,0,3)),white)
        case 2:
            fill(rotated(tray1,180,50,31),ice)
            fill(offset(tray1,0,37),white)
        case 3:
            let step=path("M 16 39 Q 16 16 39 16 L 81 16 Q 84 16 84 19 L 84 53 Q 84 56 81 56 L 69 56 C 53 56 54 39 38 39 Z")
            fill(step,ice);fill(rotated(step,180),white)
        default:
            let bent=path("M 17 51 L 17 31 Q 17 14 34 14 L 81 14 Q 84 14 84 17 Q 84 32 69 32 L 54 32 C 41 32 45 51 32 51 Z")
            fill(bent,white);fill(rotated(bent,180),yellow)
        }
    case 3:
        fill(sq,jade)
        let top=rotated(wing,-18,50,31)
        switch j {
        case 0:
            fill(top,white)
            fill(box(52,38,27,19,6),yellow)
            fill(tub,white)
        case 1:
            fill(rotated(box(14,22,71,17,5),-18,49,30),mint)
            fill(cut(tub,pull),white)
        case 2:
            fill(top,mint)
            fill(cut(tub,pull),white)
        case 3:
            fill(rotated(wing,-23,50,31),mint)
            fill(box(45,38,32,23,6),yellow)
            fill(offset(tub,0,3),white)
        default:
            fill(rotated(wing,-18,50,31),mint)
            fill(corners((14,56,4),(85,34,5),(85,82,19),(14,82,13)),white)
            fill(pull,jade)
        }
    default:
        fill(sq,col(0xfff3dc))
        let top=rotated(box(29,16,41,50,9),-25,49,41)
        switch j {
        case 0:
            fill(top,orange)
            fill(thickcut,night)
        case 1:
            fill(rotated(box(28,18,46,55,10),18),orange)
            fill(pocket,night)
        case 2:
            fill(skewcard,night)
            fill(throat,orange)
        case 3:
            fill(skewcard,night)
            fill(corners((15,31,4),(85,59,4),(85,82,16),(15,82,22)),orange2)
        default:
            fill(rotated(box(25,18,50,55,11),-17),night)
            fill(corners((14,36,3),(86,67,4),(86,82,8),(14,82,17)),blue)
            fill(corners((86,36,3),(14,67,4),(14,82,8),(86,82,17)),orange)
        }
    }
  }
}
func secondBoard(){
    save("process/02-variations",paint(1472,1150){
        fill(box(0,0,1472,1150),panel)
        text("Stash",52,59,41,graphite,.bold,.left,-1.6)
        text("Form studies    /    144 + 60 px",1420,60,22,graphite,.medium,.right,-0.35)
        for i in 0...4 {
            let y:D=145+D(i)*198
            fill(box(54,y-28,1364,1),graphite.a(0.15))
            for j in 0...4 {
                let x:D=64+D(j)*276, thumb=trial(i,j)
                masked(thumb,x,y,144)
                masked(thumb,x+170,y+84,60)
                text("\(["A","B","C","D","E"][i])\(j+1)",x+170,y+16,18,graphite,.medium,.left,0,true)
            }
        }
    })
}
