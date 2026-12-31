import AppKit

func proof(_ row:Int,_ v:Int)->CGImage {
    paint(100,100,4) {
        let y=butter, w=white, b=blue, n=ink, mint=col(0xb9ffcc), rust=col(0xfe532e), sea=col(0x053b39)
        func field(_ c:C){fill(sq,c)}
        func fillet(_ d:String,_ c:C,_ t:D=3) {f(d,c);l(d,c,t)}
        switch row {
        case 0:
            field(v == 2 ? y:b)
            let color=v==2 ? b:w,tab=v==2 ? n:y
            if v==0 {
                fillet("M 17 40 L 17 34 Q 17 20 31 20 L 83 20 L 83 26 Q 83 40 69 40 L 61 40 L 61 55 L 39 66 L 39 40 Z",color)
                fillet("M 27 80 L 75 56 L 75 60 Q 75 80 55 80 Z",tab)
            } else if v==1 {
                fillet("M 18 39 L 18 33 Q 18 19 32 19 L 82 19 L 82 25 Q 82 39 68 39 L 61 39 L 61 58 L 39 69 L 39 39 Z",color)
                fillet("M 39 78 L 76 59 L 76 63 Q 76 81 58 81 L 39 81 Z",tab)
            } else if v==2 {
                fillet("M 16 40 L 16 33 Q 16 20 29 20 L 84 20 L 84 27 Q 84 40 71 40 L 61 40 L 61 56 L 39 67 L 39 40 Z",color)
                fillet("M 22 78 L 74 52 L 74 57 Q 74 80 51 80 L 22 80 Z",tab)
            } else {
                fillet("M 17 40 L 17 34 Q 17 20 31 20 L 83 20 L 83 26 Q 83 40 69 40 L 61 40 L 61 72 L 39 72 L 39 40 Z",color)
                fillet("M 27 76 L 72 48 L 72 59 Q 72 81 50 81 L 27 81 Z",tab)
            }
        case 1:
            field([n,b,y,sea][v])
            tilt(50,50,v==3 ? 14 : -14){
                fill(box(25,17,55,51,10),[y,y,b,mint][v])
            }
            let front=[w,w,n,w][v]
            switch v {
            case 0:fillet("M 16 38 L 84 55 L 84 64 Q 84 80 68 80 L 32 80 Q 16 80 16 64 Z",front)
            case 1:fillet("M 16 34 L 84 51 L 84 60 Q 84 80 64 80 L 36 80 Q 16 80 16 60 Z",front)
                fill(box(40,59,20,6,3),b)
            case 2:fillet("M 16 36 L 84 53 L 84 58 Q 84 80 62 80 L 38 80 Q 16 80 16 58 Z",front)
                f("M 16 36 L 84 53 L 49 62 Z",w)
            default:fillet("M 16 56 L 84 39 L 84 63 Q 84 81 66 81 L 34 81 Q 16 81 16 63 Z",front)
            }
        case 2:
            field([n,y,sea,w][v])
            let corners=[y,n,mint,b][v]
            for i in 0...1 {
                tilt(50,50,D(i)*180){
                    if v==1 {
                        fillet("M 18 58 L 18 36 Q 18 18 36 18 L 58 18 Z",corners)
                    } else if v==2{
                        fillet("M 18 58 L 18 36 Q 18 18 36 18 L 58 18 Q 18 20 18 58 Z",corners,6)
                    } else {
                        fillet("M 17 55 L 17 33 Q 17 17 33 17 L 55 17 Z",corners)
                    }
                }
            }
            fill(dot(50,50,v==2 ? 19:15.5),[w,b,w,rust][v])
        case 3:
            field([rust,n,y,sea][v])
            if v==3 {
                fillet("M 16 48 Q 16 18 46 18 L 82 18 L 82 50 Q 82 82 50 82 L 16 82 Z",w)
                fillet("M 16 82 Q 16 46 52 46 L 66 46 L 30 82 Z",mint)
                f("M 30 82 L 66 46 Q 66 82 30 82 Z",sea)
            } else {
                let stem=[n,b,n][v]
                f("M 29 31 Q 29 14 50 14 L 50 55 Q 50 69 77 60 L 77 80 C 55 89 29 85 29 61 Z",stem)
                if v==0 {
                    fillet("M 16 50 Q 16 33 33 33 L 78 33 Q 78 50 61 50 Z",w)
                } else if v==1 {
                    fillet("M 18 51 Q 18 32 37 32 L 78 32 L 78 36 Q 78 51 63 51 Z",y)
                    f("M 29 48 L 50 33 L 50 51 L 29 51 Z",w)
                } else {
                    fillet("M 17 51 Q 17 33 35 33 L 78 33 Q 78 51 60 51 Z",b)
                    f("M 51 64 L 77 60 L 77 80 Z",w)
                }
            }
        default:
            field([b,rust,y,col(0xfff7e6)][v])
            let photo=[w,w,w,n][v], corner=[y,n,b,rust][v],sun=[y,rust,b,y][v]
            tilt(50,50,v==1 ? 0:-11) {
                fill(box(21,18,56,62,10),photo)
                fill(dot(39,36,10),sun)
                if v != 2 {
                    clip(box(21,18,56,62,10)){f("M 13 69 L 77 32 L 77 88 L 13 88 Z",[col(0x95afff),col(0xffb597),n,col(0x6582e2)][v])}
                }
            }
            if v==1 {
                fillet("M 28 81 L 80 29 L 80 63 Q 80 81 62 81 Z",corner)
            } else {
                fillet("M 37 81 L 83 35 L 83 63 Q 83 81 65 81 Z",corner)
            }
        }
    }
}
func proofBoard(){
    save("process/02-refinements",paint(1200,1220){
        fill(box(0,0,1200,1220),col(0xe8ecf4))
        for r in 0..<5 {
            for j in 0..<4 {
                move(D(j)*292+28,D(r)*238+22){
                    let im=proof(r,j)
                    masked(im,0,0,202)
                    masked(im,220,72,60)
                    text("\(Array("ABCDE")[r])\(j+1)",250,154,14,ink,.semibold,.mid,0,true)
                }
            }
        }
    })
}
func alternate(_ row:Int,_ v:Int)->CGImage {
    paint(100,100,4){
        let n=ink, b=blue, w=white, m=col(0xaaef90)
        func fillet(_ d:String,_ c:C,_ t:D=3) {f(d,c);l(d,c,t)}
        if row==0 {
            grad(sq,[col(0xffed88),col(0xffd748),col(0xffba24)],20,0,78,104)
            let d=path("M 16 51 L 16 33 C 16 21.8 21.8 16 33 16 L 51 16 C 53.8 16 54.45 18.15 52.4 20.2 L 20.2 52.4 C 18.15 54.45 16 53.8 16 51 Z")
            switch v{
            case 0:
                fill(dot(39,39,21.5),b)
                fillet("M 17 80 L 80 17 Q 83 17 83 20 L 83 57 Q 83 83 57 83 L 20 83 Q 17 83 17 80 Z",n)
            case 1:
                fill(dot(39,39,21.5),b)
                fillet("M 17 80 L 32 65 C 54 69 69 54 65 32 L 80 17 Q 83 17 83 20 L 83 57 Q 83 83 57 83 L 20 83 Q 17 83 17 80 Z",n)
            case 2:
                fill(dot(39,39,20),b)
                fillet("M 19 65 L 47 65 Q 65 65 65 47 L 65 19 Q 83 19 83 37 L 83 57 Q 83 83 57 83 L 37 83 Q 19 83 19 65 Z",n)
            case 3:
                fill(dot(40,40,21),b)
                fillet("M 16 78 L 46 48 L 78 16 Q 82 16 82 20 L 82 57 Q 82 82 57 82 L 20 82 Q 16 82 16 78 Z",n)
                fillet("M 39 56 L 56 39 Q 56 56 39 56 Z",w)
            case 4:
                fill(d,n)
                tilt(50,50,180){
                    fillet("M 16 59 L 16 36 C 16 22 22 16 36 16 L 59 16 Q 24 24 16 59 Z",n,4)
                }
                fill(dot(51,51,16),b)
            default:break
            }
        } else {
            grad(sq,[col(0x087462),col(0x00493f),col(0x003532)],0,0,80,99)
            switch v{
            case 0:
                fillet("M 16 48 Q 16 18 46 18 L 82 18 L 82 50 Q 82 82 50 82 L 16 82 Z",w)
                fillet("M 16 82 Q 16 46 52 46 L 66 46 L 30 82 Z",m)
                f("M 30 82 L 66 46 Q 66 82 30 82 Z",col(0x076043))
            case 1:
                fillet("M 27 37 L 27 34 Q 27 15 48 15 L 48 56 Q 48 64 56 64 L 78 64 L 61 82 L 52 82 Q 27 82 27 57 Z",m)
                fillet("M 15 49 Q 15 32.5 33 32.5 L 81 32.5 Q 81 49 64 49 Z",w)
                fillet("M 61 82 L 80 63 L 80 66 Q 80 82 61 82 Z",w)
            case 2:
                fillet("M 25 41 Q 25 17 48 17 L 48 57 Q 48 64 56 64 L 78 64 L 61 82 L 52 82 Q 25 82 25 57 Z",m)
                fillet("M 25 41 Q 25 17 48 17 L 82 17 L 82 21 Q 82 41 61 41 Z",w)
                f("M 48 17 L 48 41 L 25 41 Z",col(0x4dbb64))
                fillet("M 61 82 L 80 63 L 80 66 Q 80 82 61 82 Z",w)
            case 3:
                fillet("M 16 41 L 16 36 Q 16 18 34 18 L 82 18 L 82 23 Q 82 41 64 41 L 60 41 L 60 63 Q 60 82 40 82 L 40 41 Z",m)
                fillet("M 16 41 L 16 36 Q 16 18 34 18 L 82 18 L 82 23 Q 82 41 64 41 Z",w)
                f("M 40 41 L 60 19 L 60 41 Z",col(0x76cf64))
            case 4:
                fillet("M 25 35 L 25 33 Q 25 15 46 15 L 46 54 Q 46 63 56 63 L 80 63 L 73 82 L 51 82 Q 25 82 25 57 Z",m)
                fillet("M 15 52 L 15 50 Q 15 32 32 32 L 80 32 L 80 34 Q 80 52 63 52 Z",w)
                fillet("M 56 82 L 80 58 L 80 62 Q 80 82 60 82 Z",w)
                f("M 25 52 L 46 31 L 46 52 Z",col(0x69ca62))
            default:break
            }
        }
    }
}
func alternates(){
    save("process/03-silhouettes",paint(1290,720){
        fill(box(0,0,1290,720),col(0xe8ecf4))
        for r in 0..<2 {
            for j in 0..<5 {
                move(D(j)*250+40,D(r)*343+26){
                    let im=alternate(r,j)
                    masked(im,0,0,210)
                    masked(im,75,231,60)
                    text("\(["C","D"][r])\(j+5)",105,310,14,ink,.semibold,.mid,0,true)
                }
            }
        }
    })
}
