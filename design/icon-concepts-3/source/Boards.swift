import AppKit

// Custom lettering. The initial is redrawn for the looser counter and lighter
// weight of the lowercase letters. The cut retains the icon's 1-in-2 slope.
func wordmark(_ x:D,_ y:D,_ height:D,_ color:C,_ accent:C) {
    move(x,y,height/64) {
        f("""
        M 0 15 L 0 13 Q 0 0 14 0 L 57 0 Q 59 0 59 2
        L 59 4 Q 59 17 46 17 L 39 17 L 39 42
        Q 39 43 37.8 43.6 L 22.8 51.1 Q 20.5 52.25 20.5 50
        L 20.5 17 L 2 17 Q 0 17 0 15 Z
        """,color)
        f("""
        M 13 61.5 L 44 46 Q 46.5 44.75 46.5 47.5 L 46.5 48.5
        C 46.5 59.5 40 64 31 64 L 13.5 64 C 11.8 64 11.5 62.25 13 61.5 Z
        """,accent)
        f("""
        M 50 20 L 67 20 L 67 43 Q 67 51 74 51
        C 79 51 82 47.5 82 42 L 82 20 L 99 20 L 99 64 L 82.5 64
        L 82.5 58.5 C 79.3 62.6 74.8 65 68 65
        C 56 65 50 57.5 50 46 Z
        """,color)
        f("""
        M 152 34 L 137 39 C 135.8 35 133 32.7 128.5 32.7
        C 123 32.7 120 36.5 120 42 C 120 47.6 123.2 51.3 128.5 51.3
        C 133 51.3 135.9 48.8 137.3 44.9 L 152.2 50
        C 149.5 59.8 140.6 65 128 65 C 113.2 65 103 55.7 103 42
        C 103 28 113.2 19 128.5 19 C 141 19 149.3 24.8 152 34 Z
        """,color)
        f("""
        M 156 0 L 173 0 L 173 34.3 L 185.4 20 L 205.8 20
        L 188 39.4 L 207.4 64 L 186.7 64 L 176.4 50.1 L 173 53.8
        L 173 64 L 156 64 Z
        """,color)
    }
}
let mist=col(0xf2f4fa), slate=col(0x525b73)
func contact(){
    let width:D=1800
    save("contact",paint(width,860){
        fill(box(0,0,width,860),mist)
        text("Tuck",78,84,58,ink,.bold,.left,-2.3)
        text("App icon studies",1720,86,28,ink,.medium,.right,-0.7)
        fill(box(80,153,1640,1.5),ink.a(0.16))
        for (j,id) in ids.enumerated(){
            let cx=D(j)*340+220
            masked(masters[id]!,cx-140,222,280)
            let name=names[j]
            text("\(id)   /   \(name)",cx,569,28,ink,.semibold,.mid,-0.6)
        }
        fill(box(80,640,1640,1.5),ink.a(0.16))
        text("60 px",80,740,19,slate,.medium,.left,0,true)
        for (j,id) in ids.enumerated() {
            masked(masters[id]!,D(j)*340+190,710,60)
        }
    })
}
func device(){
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
        for (i,name) in ["Calendar","Weather","Clock","Camera","Notes","Tuck","Mail","Maps","Reminders","Music","Books","Photos"].enumerated(){
            let x=D(i%4)*89+31.5,y=D(i/4)*99+77
            masked(name == "Tuck" ? masters["A"]! : generic(name),x,y,60)
            shade(black.a(0.65),3.5,0,1){text(name,x+30,y+72,12,white,.medium,.mid,-0.15)}
        }
    }
}
func identity(){
    let dark=artwork("A",.night), tint=artwork("A",.tint)
    let variants=[masters["A"]!, dark, tint]
    save("sheet-A",paint(1800,1320){
        let top=box(0,0,1800,680)
        grad(top,[col(0x3858ff),blue,col(0x1b26c0)],75,0,842,880)
        clip(top){
            grad(path("M 270 705 L 1930 -125 L 2020 -130 L 2020 750 L 270 750 Z"),[col(0x637fff,0.35),blue.a(0.05)],800,440,970,780)
            move(886,124,2.1){device()}
            wordmark(96,243,200,white,butter)
            text("A   /   Slip",96,81,25,white,.semibold,.left,-0.34)
        }
        fill(box(0,680,1800,640),col(0x12131a))
        for (i,im) in variants.enumerated(){
            let center=340+D(i)*560
            masked(im,center-153,780,306)
            masked(im,center-30,1145,60)
            text(["Default","Dark","Tinted"][i],center,1250,24,white,.medium,.mid,-0.3)
        }
    })
}
