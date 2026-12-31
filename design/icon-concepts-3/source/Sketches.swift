import AppKit

let studies = [
    "Return", "Underlap", "Turn", "Slot",
    "Pocket T", "Cutout", "Slip", "Weave",
    "Setting", "Cradle", "Inlay", "Bookend",
    "Locator", "Mounted", "Sunprint", "Frame",
    "Foldback", "Index", "Nest", "Pull",
    "Shelf", "Pair", "Curl", "Stack"
]
func study(_ i:Int) -> CGImage {
    paint(100,100,3) {
        let b=blue, y=butter, w=white, n=ink, p=col(0x93baff), o=col(0xe99713)
        fill(sq,b)
        switch i {
        case 1: // crossbar is one rolled slip
            f("M 27 19 L 73 19 Q 84 19 84 30 L 84 41 L 61 41 L 61 72 Q 61 83 50 83 L 38 83 L 38 41 L 16 41 L 16 30 Q 16 19 27 19 Z",y)
            f("M 38 41 L 61 41 L 38 64 Z",o)
        case 2: // bottom of a letter disappears into a cut
            fill(sq,y)
            f("M 17 37 Q 17 18 35 18 L 83 18 Q 83 38 65 38 L 61 38 L 61 62 L 39 72 L 39 38 L 17 38 Z",b)
            l("M 24 83 L 76 60",n,6)
        case 3: // bent tape
            f("M 16 40 L 16 30 Q 16 19 27 19 L 61 19 Q 83 19 83 40 L 61 40 L 61 66 Q 61 82 39 82 L 39 40 Z",w)
            f("M 61 19 L 83 40 L 61 40 Z",y)
        case 4: // one letter passes through a horizontal slit
            fill(sq,n)
            fill(box(16,18,68,20,9),y)
            f("M 39 27 L 61 27 L 61 59 L 39 59 Z",y)
            f("M 23 65 L 77 65 Q 77 81 61 81 L 39 81 Q 23 81 23 65 Z",p)
        case 5: // negative space T
            fill(box(17,17,66,16,8),y)
            f("M 17 40 L 34 40 Q 40 40 40 46 L 40 82 Q 17 82 17 59 Z",w)
            f("M 83 40 L 66 40 Q 60 40 60 46 L 60 82 Q 83 82 83 59 Z",w)
        case 6: // fold an inset T
            fill(box(17,17,66,66,16),y)
            f("M 28 34 L 72 34 L 72 46 L 56 46 L 56 83 L 44 83 L 44 46 L 28 46 Z",b)
            f("M 56 83 L 77 62 L 56 62 Z",o)
        case 7: // folded over a diagonal pocket
            f("M 17 39 L 17 30 Q 17 19 28 19 L 83 19 L 83 28 Q 83 39 72 39 L 61 39 L 61 56 L 39 66 L 39 39 Z",w)
            f("M 28 78 L 73 57 Q 73 81 49 81 L 28 81 Z",y)
        case 8: // woven lowercase t
            fill(sq,y)
            f("M 28 33 L 28 29 Q 28 14 48 14 L 48 59 Q 48 72 75 61 L 75 80 Q 28 95 28 59 Z",n)
            f("M 14 52 L 14 46 Q 14 33 28 33 L 78 33 Q 78 52 63 52 Z",b)
        case 9: // dot in asymmetric pocket
            fill(dot(58,35,21),y)
            f("M 16 32 L 43 53 Q 53 61 68 53 L 84 44 L 84 60 Q 84 83 61 83 L 39 83 Q 16 83 16 60 Z",w)
        case 10: // item in U
            fill(sq,y)
            fill(dot(50,35,17),b)
            f("M 16 31 Q 32 31 32 45 C 32 73 68 73 68 45 Q 68 31 84 31 L 84 51 C 84 96 16 96 16 51 Z",n)
        case 11: // corner spiral
            fill(sq,col(0x132e36))
            f("M 17 18 L 83 18 L 83 37 L 37 37 L 37 83 L 17 83 Z",w)
            fill(dot(65,65,18),col(0xaff686))
        case 12: // channel
            f("M 16 20 Q 34 20 34 38 L 34 63 L 62 63 Q 80 63 80 81 L 34 81 Q 16 81 16 63 Z",w)
            fill(dot(62,37,19),y)
        case 13: // diagonal fold catches a dot
            fill(sq,y)
            fill(dot(39,38,19),b)
            f("M 15 78 L 80 13 Q 84 13 84 21 L 84 60 Q 84 84 60 84 L 19 84 Q 14 84 15 78 Z",n)
        case 14: // two photo corners
            fill(sq,n)
            f("M 17 53 L 17 28 Q 17 17 28 17 L 53 17 Z M 47 83 L 83 47 L 83 72 Q 83 83 72 83 Z",y)
            fill(dot(50,50,15),w)
        case 15: // photo
            tilt(50,50,-12) {
                fill(box(22,18,56,63,9),w)
                fill(dot(41,37,10),y)
                f("M 22 71 L 78 40 L 78 74 Q 78 81 71 81 L 29 81 Q 22 81 22 71 Z",p)
            }
            f("M 46 82 L 85 43 L 85 70 Q 85 82 72 82 Z",y)
        case 16: // window
            fill(sq,col(0xff6045))
            fill(cut(box(17,17,66,66,13),box(30,30,40,40,4)),w)
            f("M 34 83 L 83 34 L 83 71 Q 83 83 71 83 Z",n)
        case 17: // corner turned over
            fill(sq,y)
            f("M 18 30 Q 18 18 30 18 L 82 18 L 82 48 L 48 82 L 18 82 Z",b)
            f("M 48 82 L 48 60 Q 48 48 60 48 L 82 48 Z",w)
        case 18: // a tilted record caught in a slot
            tilt(50,50,-15){fill(box(26,17,54,58,10),y)}
            f("M 14 39 L 86 58 L 86 65 Q 86 81 70 81 L 30 81 Q 14 81 14 65 Z",w)
        case 19: // nested slip
            fill(sq,n)
            tilt(50,50,14){fill(box(20,18,55,56,10),w)}
            f("M 16 62 L 64 62 L 64 39 Q 64 28 83 28 L 83 64 Q 83 81 66 81 L 32 81 Q 16 81 16 62 Z",y)
        case 20: // index drawer with notch
            fill(sq,col(0xf5f3ed))
            fill(box(23,20,54,49,10),y)
            f("M 15 37 L 37 37 C 37 57 63 57 63 37 L 85 37 L 85 66 Q 85 81 70 81 L 30 81 Q 15 81 15 66 Z",b)
        case 21: // two compartments
            fill(sq,n)
            fill(box(17,17,37,37,9),y)
            fill(box(61,17,22,37,9),w)
            fill(box(17,61,66,22,9),w)
        case 22: // two interleaved corner mounts
            fill(sq,col(0x073e36))
            f("M 16 39 L 16 28 Q 16 17 27 17 L 84 17 L 84 39 L 61 62 L 61 39 Z",col(0xbfff93))
            f("M 16 61 L 39 38 L 39 61 L 84 61 L 84 72 Q 84 83 73 83 L 16 83 Z",w)
        case 23: // curled back slip
            f("M 16 51 Q 16 19 48 19 L 83 19 L 83 49 Q 83 81 51 81 L 16 81 Z",w)
            f("M 16 81 Q 16 48 49 48 L 65 48 L 32 81 Z",y)
            f("M 32 81 L 65 48 Q 65 81 32 81 Z",n)
        case 24: // tilted over a cover
            fill(sq,y)
            tilt(50,55,-22){fill(box(22,18,55,55,9),n)}
            tilt(50,55,-10){fill(box(24,26,55,49,9),w)}
            f("M 16 46 L 84 46 L 84 66 Q 84 82 68 82 L 32 82 Q 16 82 16 66 Z",b)
        default: break
        }
    }
}
