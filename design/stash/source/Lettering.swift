import AppKit

// Outlines on a 70-unit cap height. Curved forms overshoot by one unit.
// The t has the same leading curve as the foot of the S.
func typeWidth(_ v:V) -> V {
    var t=CGAffineTransform(scaleX:0.945,y:1)
    return offset(v,-17.35,-15.25).copy(using:&t)!
}
let capital=typeWidth(ribbon)
let capClip=typeWidth(crease)
let capFoot=typeWidth(lip)
let lowercaseT=path("""
M 0 31 L 0 24 C 0 19 3 16 8 16 L 9 16 L 9 12
C 9 5 13 1 20 1 L 26 1 L 26 16 L 40 16 L 40 21 C 40 27.5 36.5 31 30 31 L 26 31 L 26 47
C 26 53 28.5 55.5 34.5 55.5 L 40 55.5 L 40 70 L 31 70
C 16.5 70 9 62.5 9 48 L 9 31 Z
""")
let lowercaseA=path("""
M 24 15 C 32 15 37 18 40 23 L 40 16 L 57 16 L 57 70 L 40 70 L 40 63
C 36.5 68.5 31.5 71 24 71 C 10 71 0 59 0 43 C 0 27 10 15 24 15 Z
M 29 30 C 21.5 30 17 35.5 17 43 C 17 50.5 21.5 56 29 56
C 36.5 56 40.75 50.5 40.75 43 C 40.75 35.5 36.5 30 29 30 Z
""")
let lowercaseS=path("""
M 25 14.7 C 38.6 14.7 47 20.5 48.3 31.1 L 33.6 33.65
C 32.9 29.5 29.3 27 24.7 27 C 20.4 27 18 28.55 18 31.1
C 18 33.65 20.5 34.8 26 36 L 32.875 37.5
C 44.15 39.96 49.5 44.5 49.5 53.1 C 49.5 64.3 40.3 71.3 25.2 71.3
C 10.8 71.3 1.4 64.7 0 54.2 L 15.4 51.75
C 16.45 56.5 20.25 59 25.9 59 C 30.65 59 33.2 57.5 33.2 54.85
C 33.2 52.45 30.9 51.1 25.4 49.9 L 17.15 48.1
C 6.15 45.7 1.5 40.6 1.5 32.45 C 1.5 21.9 10.7 14.7 25 14.7 Z
""")
let lowercaseH=path("""
M 0 0 L 17 0 L 17 23.5 C 20.4 18.2 26 15 33.5 15
C 45.9 15 53.5 23 53.5 37 L 53.5 70 L 36.5 70 L 36.5 40.5
C 36.5 34 33.5 30.5 27.4 30.5 C 20.9 30.5 17 34.7 17 42 L 17 70 L 0 70 Z
""")
let lettersLower=cut(offset(lowercaseT,62.1,0),offset(lowercaseA,104.3,0),
                     offset(lowercaseS,165.8,0),offset(lowercaseH,219.8,0))

func wordmark(_ x:D,_ y:D,_ height:D,_ fg:C,_ accent:Bool=true) {
    move(x,y,height/70) {
        fill(capital,fg);fill(lettersLower,fg)
        if accent {
            clip(capital){
                fill(capClip,col(0xff8c18));fill(capFoot,col(0xffd33a))
            }
        }
    }
}
