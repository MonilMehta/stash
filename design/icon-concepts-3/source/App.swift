import AppKit

let canvas=col(0xe8ecf4), secondary=col(0x535a7a)
let photoRoot="../../Tuck/"
func chevron(_ x:D,_ y:D,_ c:C){
    move(x,y){l("M -2 -4 L 2 0 L -2 4",c,1.9)}
}
func placeChip(_ x:D,_ width:D,_ label:String,_ i:Int){
    move(x,122){
        let shape=box(0,0,width,34,17)
        fill(shape,white.a(0.84))
        stroke(shape,white,0.65)
        move(19,17){
            if i==0 {
                l("M -5 6 L -5 -6 Q -5 -7 -4 -7 L 4 -7 Q 5 -7 5 -6 L 5 6 M -7 6 L 7 6",blue,1.5)
                fill(dot(2.2,0.5,1),blue)
            } else if i==1 {
                stroke(box(-7,-6.5,14,13,2.5),blue,1.5)
                stroke(dot(-1,0,2.6),blue,1.5)
                l("M 4 -2 L 4 2",blue,1.4)
            } else {
                l("M -7 -4 L 7 -4 L 7 -1 L -7 -1 Z M -5 -1 L -5 6 M 5 -1 L 5 6 M -5 2 L 0 2 L 0 -1",blue,1.45)
            }
        }
        text(label,32,17,14,ink,.semibold,.left,-0.28)
    }
}
func header(){
    wordmark(19,68,34,blue,butter)
    stroke(dot(369,85,10.25),blue,1.8)
    text("?",369,85,15,blue,.bold,.mid)
    placeChip(17,96,"Hallway",0)
    placeChip(120,132,"Bedroom safe",1)
    placeChip(259,78,"Desk",2)
    text("All",350,139,15,blue,.semibold,.left,-0.3)
    chevron(378,139,blue)
    let n=text("Expires Jan 17",21,184,15,blue,.semibold,.left,-0.25)
    let m=text("  ·  Headphones receipt",21+n,184,15,ink,.regular,.left,-0.25)
    chevron(34+n+m,184,secondary)
}
func card(_ name:String,_ title:String,_ place:String,_ spot:String,_ x:D,_ y:D,_ w:D,_ h:D,_ angle:D,_ style:Int){
    let photo=load(photoRoot+name)
    let a=D(photo.width)/D(photo.height)
    let ph=(w-6)/a
    move(x,y) {
        tilt(0,h/2,angle){
            let print=box(-w/2,0,w,h,14)
            shade(ink.a(0.16),7,0,3.8) {fill(print,white)}
            shade(ink.a(0.13),1,0,0.9) {fill(print,white)}
            clip(box(3-w/2,3,w-6,h-6,11)){
                image(photo,3-w/2,(h-ph)/2,w-6,ph)
            }
            if style == 1 {
                move(w/2-51.2,h-54.7,0.69) {
                    shade(ink.a(0.26),3,0,-0.5) {fill(flap,butter)}
                    grad(flap,[col(0xffef94),butter,col(0xffbd24)],55,62,65,85)
                    rim(flap)
                }
            }
        }
        text(title,0,h+23,17,ink,.semibold,.mid,-0.38)
        let fw:D=["Hallway":77, "Bedroom safe":115, "Desk":56, "Backpack":91][place]!
        if style == 0 {
            fill(box(-fw/2,h+39,fw,26,13),butter)
            text(place,0,h+52,14,ink,.medium,.mid,-0.23)
        } else {
            text(place+" · "+spot,0,h+46,13,secondary,.medium,.mid,-0.25)
        }
    }
}
func dock(){
    let field=box(16,778,300,56,28)
    shade(ink.a(0.15),10,0,3){fill(field,col(0xf7f9ff))}
    grad(field,[white.a(0.75),canvas.a(0.53)],0,778,0,835)
    stroke(field,white,1.15)
    stroke(dot(42,805,7),blue,2.2)
    l("M 47 810 L 52 815",blue,2.2)
    text("Where did I put…",61.5,806,17,secondary,.regular,.left,-0.38)
    let button=dot(357,806,29)
    shade(blue.a(0.26),8,0,4){fill(button,blue)}
    grad(button,[col(0x425afd),blue,col(0x1f2ed2)],351,777,364,836)
    rim(button,0.8,1.25)
    move(357,806){
        let body=path("M -14 -5 Q -14 -9 -10 -9 L -7 -9 L -5 -12 L 5 -12 L 7 -9 L 10 -9 Q 14 -9 14 -5 L 14 6 Q 14 10 10 10 L -10 10 Q -14 10 -14 6 Z")
        fill(cut(body,dot(0,0,6.2)),white)
        fill(dot(0,0,4.3),white)
    }
    fill(box(133,860,136,5,2.5),black)
}
func application(_ style:Int=0)->CGImage{
    paint(402,874,3) {
        fill(box(0,0,402,874),canvas)
        status(ink,402)
        header()
        card("Features/Welcome/keys.jpg","Car keys","Hallway","Top drawer",108,218,170,171,-2.8,style)
        card("Samples/sample-passport.jpg","Passport","Bedroom safe","Blue folder",303,247,152,179,2.6,style)
        card("Samples/sample-receipt.jpg","Headphones receipt","Desk","Second drawer",108,484,156,193,2.2,style)
        card("Samples/sample-headphones.jpg","Headphones","Backpack","Front pocket",303,518,158,164,-2.6,style)
        dock()
    }
}
