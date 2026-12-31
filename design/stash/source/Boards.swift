import AppKit

let boardPaper=col(0xf4f5f9)
let boardType=col(0x141728)
let secondary=col(0x606477)

func contactSheet(_ icons:[CGImage]){
    save("contact",paint(1800,854) {
        fill(box(0,0,1800,854),boardPaper)
        wordmark(78,60,53,boardType,false)
        text("App icon studies",1722,87,28,boardType,.medium,.right,-0.62)
        for y:D in [158,641] {fill(box(78,y,1644,1.5),boardType.a(0.14))}
        for i in 0...4 {
            let x=D(i)*340+220
            masked(icons[i],x-142,223,284)
            text("\(letters[i])   /   \(titles[i])",x,573,28,boardType,.semibold,.mid,-0.48)
            masked(icons[i],x-30,710,60)
        }
        text("60 px",78,740,19,secondary,.medium,.left,0,true)
    })
}
func brandSheet(_ versions:[CGImage]) {
    let wide:D=1800, high:D=1440
    save("sheet-A",paint(wide,high) {
        fill(box(0,0,wide,high),boardPaper)
        let hero=box(0,0,wide,800)
        clip(hero) {
            wash(hero,[0x23283f,0x12162a,0x0b0d19],38,-70,840,840)
            glow(hero,[col(0x506196,0.45),col(0x3d4e90,0)],1530,22,820)
            // The crease on the backdrop repeats the angle of the cross stroke.
            grad(path("M 0 498 L 0 810 L 640 818 Z"),[col(0x334169,0.26),col(0x212946,0)],18,507,18,820)
            move(952,98,1.86){device(versions[0])}
            text("A   /   Fold",96,84,25,white,.medium,.left,-0.33)
            wordmark(96,306,190,white)
        }
        for (i,name) in ["Default","Dark","Tinted"].enumerated(){
            let x=D(i)*566+334
            masked(versions[i],x-155,887,310)
            masked(versions[i],x-30,1251,60)
            text(name,x,1364,25,boardType,.medium,.mid,-0.3)
        }
    })
}
func downsample(_ draw:()->Void) -> CGImage {
    let source=paint(100,100,30.72,draw)
    return paint(1024,1024){ image(source,0,0,1024,1024) }
}
func exportIcons(){
    for i in 0...4 {
        let selection=chosen[i]
        save(letters[i],downsample{finish(i,selection)})
    }
    save("source/A-dark",downsample{foldArt(0,inkDark)})
    save("source/A-tinted",downsample{foldArt(0,mintInk)})
}
