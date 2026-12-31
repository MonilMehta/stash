import AppKit
struct Drawing: Codable {
    let name: String
    let layers: [[String]]
}
func sketches(_ name: String) -> [Drawing] {
    let data = try! Data(contentsOf:URL(fileURLWithPath:"source/"+name+".json"))
    return try! JSONDecoder().decode([Drawing].self,from:data)
}
func form(_ d:String) -> V {
    if d.hasPrefix("circle") {
        let t=d.split(separator:" ").dropFirst().map{D(Double($0)!)}
        return dot(t[0],t[1],t[2])
    }
    return path(d)
}
let umber = col(0x2d1f24)
let vellum = col(0xfff8ea)
let copper = col(0xd74c19)
let honey = col(0xffae20)
func roughs(_ series:[String],_ title:String,_ output:String) {
    let art=series.flatMap(sketches)
    let w:D=1520, h:D=132+188*D((art.count+4)/5)
    save(output,paint(w,h){
        fill(box(0,0,w,h),col(0xf5f1ed))
        text("Squirrel",40,54,43,umber,.bold,.left,-1.7)
        text(title,w-42,55,24,umber,.medium,.right,-0.7)
        for (i,d) in art.enumerated(){
            let x=40+D(i%5)*292, y=108+D(i/5)*188
            let m=paint(100,100,4){
                fill(sq,vellum)
                for layer in d.layers{
                    fill(form(layer[1]),["paper":vellum,"accent":copper,"ink":umber,"gold":honey][layer[0]]!)
                }
            }
            image(m,x,y,156,156)
            masked(m,x+182,y+8,60,false)
            text(String(format:"%02d",i+1),x+182,y+100,15,copper,.semibold,.left,0,true)
            text(d.name,x+182,y+125,14,umber,.medium,.left,-0.3)
        }
    })
}
func colors(){
    let t=sketches("tuning"), s=sketches("studies"), p=sketches("poses"), r=sketches("sweep"), q=sketches("letter")
    let list:[[(Drawing,Int,Int,Int,Int)]]=[
        [(p[1],0xfff5df,0x4a1c18,0xe84514,0xf29812),(t[3],0xfff4e3,0x892614,0xef4a0c,0xff9920),
         (t[2],0xfff5df,0x3a1716,0xe94a0f,0xff9920),(t[0],0xec4214,0xfff6e1,0xfff6e1,0xfdb731),(t[4],0xfff5df,0x993519,0xffa21a,0xffb011)],
        [(s[0],0x111327,0xfaf6ec,0xf59200,0xffdd45),(p[2],0x111327,0xf9fbff,0x536aff,0xffda46),
         (s[1],0x2840eb,0xfdfdff,0xffb400,0xffde4d),(p[2],0x202121,0xf9fbff,0xff5112,0xffbc00),(p[2],0x121328,0xf9fbff,0xffcb34,0xffcb34)],
        [(s[2],0x2036e7,0xfffaff,0xffd944,0xffd944),(s[4],0x2036e7,0xfffaff,0xffd944,0xffd944),
         (s[3],0xffd739,0x251828,0xe13c06,0x251828),(s[2],0xffd739,0x251828,0xe13c06,0x251828),(q[9],0x2337ec,0xffda45,0xfffff4,0xffda45)],
        [(s[5],0x03483c,0xf9ffda,0xb6f455,0xffffff),(s[6],0x12372f,0xf8f6e6,0xb2f981,0xfef6e2),
         (s[5],0xe9481a,0xfffae8,0xffc23b,0xffffff),(r[6],0xd43b0c,0xfff9ec,0xfff9ec,0xffffff),(s[5],0xffd835,0x17224d,0x3b4aff,0xffffff)],
        [(s[8],0xffdc3e,0x152044,0x3444eb,0xffdc3e),(p[7],0x0a473a,0xf5ffe9,0x98ec66,0xffb923),
         (s[8],0x004438,0xfffae5,0x70d980,0x004438),(s[9],0xffdc40,0x11162d,0x11162d,0xd94400),(s[8],0xf65712,0xfff9e3,0xfff9e3,0xf65712)]
    ]
    save("process/03-color",paint(1472,1322){
        fill(box(0,0,1472,1322),col(0xf4f1ee))
        text("Squirrel",45,55,43,umber,.bold,.left,-1.7)
        text("Color and detail     /     60 px",1420,55,24,umber,.medium,.right,-0.7)
        for (i,row) in list.enumerated(){
            for (j,v) in row.enumerated(){
                let im=paint(100,100,5){
                    let m=["paper":col(v.1),"ink":col(v.2),"accent":col(v.3),"gold":col(v.4)]
                    fill(sq,col(v.1))
                    for l in v.0.layers{fill(form(l[1]),m[l[0]]!)}
                }
                let x=45+282*D(j),y=120+242*D(i)
                masked(im,x,y,182)
                masked(im,x+196,y+122,60)
            }
        }
    })
}
