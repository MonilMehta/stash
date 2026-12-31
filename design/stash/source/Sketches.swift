import AppKit

let studyNames = [
    "Buckle", "Bias", "Dog-ear", "Switchback", "Scroll", "Tuck",
    "Dovetail", "Caddy", "Tracks", "Mortise", "Keyway", "Split level",
    "Slot", "Inset", "Keeper", "Slide", "Socket", "Plunge",
    "Bureau", "Thumb pull", "Reveal", "Index", "Hollow", "Folios",
    "Hinge", "Crack", "Canopy", "Lift", "Shell", "Awning",
    "Cache", "Spool", "Saddle", "Step", "Pocket S", "Relay"
]
func study(_ n:Int,_ mono:Bool=false) -> CGImage {
    paint(100,100,3.6) {
        let paper=col(0xfffcf3), gold=col(0xffbd32), base=col(0x1b2031)
        let a=mono ? graphite:paper, b=mono ? graphite:gold, c=mono ? graphite:col(0xf16b30)
        let bg=mono ? panel:base
        fill(sq,bg)
        func pair(_ v:V){ fill(v,a); fill(rotated(v,180),b) }
        func front(_ y:D=50) {
            f("M 15 \(y) L 85 \(y) L 85 59 Q 85 82 62 82 L 38 82 Q 15 82 15 59 Z",a)
        }
        let lid=box(15,19,70,20,5)
        let slip=rotated(box(32,17,36,43,7),-22)
        let channel=box(12,47,76,9,4.5)
        switch n {
        case 1:
            fill(trace("M 77 25 L 40 25 C 18 25 18 50 40 50 L 60 50 C 82 50 82 75 60 75 L 23 75",19,.butt),a)
            f("M 37 40.5 L 64 40.5 L 53 59.5 L 26 59.5 Z",b)
        case 2:
            f("M 17 38 Q 17 15 40 15 L 83 15 Q 83 34 65 34 L 38 34 L 83 54 L 83 62 Q 83 85 60 85 L 17 85 Q 17 66 35 66 L 62 66 L 17 46 Z",a)
            f("M 17 46 L 38 34 L 83 54 L 62 66 Z",b)
        case 3:
            fill(trace("M 76 26 L 39 26 C 23 26 19 42 37 47 L 63 54 C 81 59 77 75 61 75 L 24 75",19,.square),a)
            fill(corners((14,66,2),(33,66,2),(14,85,2)),b)
            fill(corners((86,34,2),(67,34,2),(86,15,2)),b)
        case 4:
            pair(corners((17,30,14),(81,11,5),(81,31,3),(17,50,2)))
            fill(corners((17,30,3),(83,50,3),(83,70,3),(17,50,3)),mono ? graphite:c)
        case 5:
            fill(trace("M 71 29 C 37 9 9 40 46 48 L 54 50 C 91 58 63 91 29 71",20,.round),a)
            fill(rotated(box(56,16,25,22,6),16,68,27),b)
        case 6:
            f("M 81 16 Q 81 35 62 35 L 39 35 L 74 56 Q 81 60 81 67 Q 81 84 64 84 L 19 84 Q 19 65 38 65 L 61 65 L 26 44 Q 19 40 19 33 Q 19 16 36 16 Z",a)
            f("M 19 84 L 38 65 L 61 65 L 79 74 Q 75 84 63 84 Z",b)
        case 7:
            pair(path("M 18 50 L 18 39 Q 18 15 42 15 L 82 15 Q 82 35 62 35 L 44 35 Q 39 35 39 40 L 39 50 Z"))
            fill(rotated(box(33,40,34,20,4),20),a)
        case 8:
            pair(path("M 18 52 L 18 39 Q 18 15 42 15 L 83 15 L 83 20 Q 83 34 69 34 L 42 34 L 60 52 Z"))
        case 9:
            pair(trace("M 73 23 L 39 23 Q 24 23 24 38 L 24 41 Q 24 53 36 53 L 41 53",16))
        case 10:
            f("M 83 16 L 83 33 L 52 33 C 44 24 32 28 32 37 Q 32 43 41 43 L 62 43 Q 83 43 83 64 Q 83 84 61 84 L 17 84 L 17 67 L 48 67 C 56 76 68 72 68 63 Q 68 57 59 57 L 38 57 Q 17 57 17 36 Q 17 16 39 16 Z",a)
            fill(box(36,30,11,10,4),b)
        case 11:
            pair(path("M 16 58 L 16 39 Q 16 16 39 16 L 84 16 L 84 23 Q 84 34 73 34 L 42 34 Q 35 34 35 41 L 35 48 Z"))
            fill(corners((25,60,4),(75,35,3),(75,40,2),(25,65,3)),c)
        case 12:
            pair(path("M 17 54 L 17 36 Q 17 16 37 16 L 83 16 L 83 34 L 57 34 Q 47 34 47 44 Q 47 54 37 54 Z"))
        case 13:
            fill(channel,a)
            fill(box(24,36,52,17,6),bg)
            fill(rotated(box(34,17,36,30,6),-18,52,32),b)
            front(52)
        case 14:
            fill(cut(box(15,28,70,54,18),box(26,23,48,42,12)),a)
            fill(box(31,13,38,47,8),b)
        case 15:
            fill(rotated(box(20,21,48,48,12),-15),b)
            fill(corners((12,64,2),(83,32,4),(83,83,22),(12,83,5)),a)
        case 16:
            fill(corners((15,34,9),(49,12,6),(83,34,8),(49,57,5)),b)
            f("M 15 44 L 46 64 Q 49 66 52 64 L 83 44 L 83 58 Q 83 63 78 66 L 52 83 Q 49 85 46 83 L 20 66 Q 15 63 15 58 Z",a)
        case 17:
            fill(rotated(box(28,17,44,44,10),45,50,39),b)
            f("M 15 39 L 42 66 Q 50 74 58 66 L 85 39 L 85 60 Q 85 82 63 82 L 37 82 Q 15 82 15 60 Z",a)
        case 18:
            fill(box(14,56,72,15,7.5),a)
            fill(box(25,48,50,15,7),bg)
            fill(corners((22,28,6),(65,13,9),(80,56,4),(32,56,4)),b)
        case 19:
            for i in 0...1 {
                move(0,35*D(i)) {
                    fill(cut(box(17,18,66,29,9),box(39,28,22,7,3.5)),i==0 ? b:a)
                }
            }
        case 20:
            let shelf=path("M 17 18 L 37 18 Q 37 29 50 29 Q 63 29 63 18 L 83 18 L 83 30 Q 83 47 66 47 L 34 47 Q 17 47 17 30 Z")
            fill(shelf,b);fill(offset(shelf,0,35),a)
        case 21:
            pair(path("M 17 41 L 17 37 Q 17 16 38 16 L 83 16 L 83 53 L 63 53 C 49 53 51 41 37 41 Z"))
        case 22:
            fill(corners((16,23,9),(45,23,3),(54,34,3),(84,34,8),(84,77,10),(16,77,10)),a)
            fill(corners((28,43,4),(86,43,4),(86,66,4),(28,66,4)),bg)
            fill(corners((34,48,3),(86,48,4),(86,61,4),(34,61,3)),b)
        case 23:
            fill(box(16,16,68,68,21),a)
            fill(box(31,31,38,38,9),bg)
            fill(box(39,39,22,22,5),b)
            fill(corners((56,31,0),(84,31,0),(84,45,0),(56,45,0)),bg)
        case 24:
            for i in 0...2 {
                move(D(i)*5,21*D(i)) {
                    fill(corners((12,14,3),(66,14,9),(78,31,2),(24,31,8)),[c,b,a][i])
                }
            }
        case 25:
            fill(rotated(lid,-18,50,29),a)
            fill(box(54,40,24,13,4),b)
            front(50)
        case 26:
            fill(corners((13,35,7),(82,12,6),(82,33,4),(13,52,4)),b)
            fill(cut(path("M 15 56 L 85 39 L 85 60 Q 85 82 63 82 L 37 82 Q 15 82 15 60 Z"),box(39,58,22,7,4)),a)
        case 27:
            f("M 13 40 Q 13 16 37 16 L 63 16 Q 87 16 87 40 Z",a)
            fill(box(31,46,38,10,5),b)
            front(62)
        case 28:
            fill(rotated(box(13,22,68,15,6),-24,47,29),b)
            fill(cut(path("M 15 49 L 85 49 L 85 62 Q 85 82 65 82 L 35 82 Q 15 82 15 62 Z"),box(38,60,24,8,4)),a)
        case 29:
            f("M 16 58 C 16 26 39 11 73 16 Q 82 17 80 24 Z",b)
            f("M 19 64 L 84 30 Q 84 83 48 83 Q 30 83 19 64 Z",a)
        case 30:
            fill(corners((12,36,5),(32,16,6),(84,16,5),(64,36,5)),a)
            fill(corners((13,42,4),(65,42,5),(65,83,14),(13,83,14)),b)
            fill(corners((70,42,2),(86,26,2),(86,63,7),(70,79,2)),a)
        case 31:
            fill(slip,b)
            f("M 14 40 L 39 54 Q 50 60 61 54 L 86 40 L 86 60 Q 86 83 63 83 L 37 83 Q 14 83 14 60 Z",a)
        case 32:
            pair(path("M 17 45 Q 17 15 45 15 L 83 15 Q 83 45 55 45 Z"))
            fill(rotated(box(40,33,20,34,7),-28),c)
        case 33:
            fill(corners((21,12,6),(75,26,8),(75,69,7),(21,55,9)),b)
            f("M 16 31 L 44 51 C 63 65 84 51 84 33 L 84 63 Q 84 83 64 83 L 36 83 Q 16 83 16 63 Z",a)
        case 34:
            fill(corners((17,15,5),(54,15,6),(54,33,3),(36,33,5),(36,53,4),(17,53,5)),b)
            fill(corners((17,59,3),(42,59,4),(42,39,5),(60,39,3),(60,20,4),(83,20,4),(83,83,19),(17,83,4)),a)
        case 35:
            fill(corners((18,16,13),(82,16,3),(82,33,7),(38,33,2),(82,55,4),(82,84,13),(18,84,4),(18,67,7),(62,67,2),(18,45,4)),a)
            fill(corners((61,39,4),(82,39,3),(82,50,3)),b)
        default:
            pair(path("M 17 52 L 17 36 Q 17 16 37 16 L 84 16 L 65 35 L 46 35 Q 37 35 37 44 L 37 60 Z"))
            fill(rotated(box(42,40,16,20,5),-30),c)
        }
    }
}
func sketchBoard() {
    save("process/01-sketches",paint(1400,1010) {
        fill(box(0,0,1400,1010),panel)
        text("Stash",54,58,41,graphite,.bold,.left,-1.6)
        text("36 studies    /    60 px",1344,60,22,graphite,.medium,.right,-0.35)
        for n in 1...36 {
            let i=n-1, x=D(i%6)*218+80, y=D(i/6)*145+139
            if i%6==0 {fill(box(56,y-28,1288,1),graphite.a(0.17))}
            masked(study(n),x,y,60,false)
            image(study(n,true),x+78,y,60,60)
            text(String(format:"%02d",n),x+4,y+89,14,graphite.a(0.61),.medium,.left,0,true)
            text(studyNames[i],x+34,y+89,16.5,graphite,.medium,.left,-0.35)
        }
    })
}
