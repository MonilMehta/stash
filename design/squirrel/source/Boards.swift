import AppKit
let darkPalette=[
    Ink(0x201e23,[0x383235,0x201c20,0x100e11],[21,0,81,94]),
    Ink(0xff5d13,[0xff9b41,0xff5b14,0xc53910],[25,13,49,82]),
    Ink(0xfff7e9,[0xfffdfa,0xfff5df,0xeec7a5],[62,21,71,84]),
    Ink(0xff741f,[0xffaf49,0xff5111],[71,55,75,70])
]
let tintPalette=[
    Ink(0x152521,[0x30433d,0x162723,0x0f1715],[8,0,84,99]),
    Ink(0x73cfb1,[0x97e4c4,0x6ad3ad,0x3da587],[30,14,45,82]),
    Ink(0xd9ffef,[0xeafff3,0xc7ffeb,0x9eedcd],[60,21,64,84]),
    Ink(0x73cfb1,[0x8bdfc3,0x5ac5a2],[71,55,75,70])
]
func contact(_ masters:[CGImage]){
    let color=col(chestnut)
    save("contact",paint(1840,860){
        fill(box(0,0,1840,860),col(0xf8f6f2))
        wordmark(78,60,246)
        text("App icon studies",1760,84,28,color,.medium,.right,-0.7)
        for y:D in [154,640] {fill(box(80,y,1680,1.5),color.a(0.17))}
        for (i,im) in masters.enumerated(){
            let a=setOfIcons[i], cx=224+D(i)*348
            masked(im,cx-144,215,288)
            text(a.id+"   /   "+a.name,cx,570,28,color,.semibold,.mid,-0.72)
            masked(im,cx-30,710,60)
        }
        text("60 px",80,740,19,color.a(0.72),.medium,.left,0,true)
    })
}
func sheet(_ day:CGImage){
    let items=[day,render(cache,darkPalette),render(cache,tintPalette)]
    save("sheet-A",paint(1840,1340){
        let top=box(0,0,1840,694)
        grad(top,[col(0xfff9ef),col(0xfff2db),col(0xf7e2c4)],117,30,1251,818)
        clip(top){
            text("A   /   Cache",86,78,26,col(chestnut),.semibold,.left,-0.57)
            symbol(56,233,225)
            wordmark(289,285,626)
            move(1034,147,1.87){device(day)}
        }
        fill(box(0,694,1840,646),col(0x151314))
        for (i,im) in items.enumerated(){
            let cx=350+D(i)*570
            masked(im,cx-156,785,312)
            masked(im,cx-30,1154,60)
            text(["Default","Dark","Tinted"][i],cx,1260,25,col(0xfffbf4),.medium,.mid,-0.55)
        }
    })
}
