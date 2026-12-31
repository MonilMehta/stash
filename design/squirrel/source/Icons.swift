import AppKit

// Units throughout are hundredths of the square, with the origin at top left.
// Each ink has a flat logo color and a directional ramp for the iPhone master.
struct Ink {
    let solid:Int, colors:[Int], axis:[D]
    init(_ c:Int, _ ramp:[Int], _ line:[D]) {solid=c; colors=ramp; axis=line}
    func apply(_ shape:V){
        grad(shape,colors.map{col($0)},axis[0],axis[1],axis[2],axis[3])
    }
}
struct Shape {
    let d:String, ink:Int
    var eye:[D] = []
    init(_ i:Int,_ data:String, _ hole:[D] = []) { d=data; ink=i; eye=hole }
    var vector:V {
        let v=form(d)
        if eye.isEmpty{return v}
        return cut(v,dot(eye[0],eye[1],eye[2]))
    }
}
struct Logo {
    let id:String, name:String, layers:[Shape]
    let palette:[Ink], shadow:Int, opacity:D, offset:[D]
    init(_ id:String, _ name:String,_ layers:[Shape],_ palette:[Ink],_ shadow:Int,_ opacity:D,_ offset:[D]){
        self.id=id; self.name=name; self.layers=layers; self.palette=palette
        self.shadow=shadow; self.opacity=opacity; self.offset=offset
    }
}

// A. The negative crescent between the curl and the back meets the haunch.
// The smaller circle is concentric with the inside of the paw.
let cache = Logo("A","Cache",[
    Shape(1,"""
    M 51.1 84
    C 27.6 84 11.5 69.3 11.5 46.1
    C 11.5 26.4 24.2 13 40.3 13
    C 52.5 13 61.1 21.5 61.1 32.4
    C 61.1 41.3 54.2 48 45.6 48
    C 38.1 48 32.1 43.4 30 36
    C 30 51 51.1 55 51.1 84 Z
    """),
    Shape(2,"""
    M 51.1 84
    C 41.9 84 35.2 77.3 35.2 68.8
    C 35.2 60.4 40.5 55 49.3 52.8
    C 59.7 50.2 65.4 42.6 65.4 32.4
    L 65.4 22.4
    C 65.4 20.9 66.3 20.3 67.7 21
    C 72.1 23.2 75 27.6 75.8 33.2
    C 81.2 34.4 85 39 89.2 44.6
    Q 90.4 46.2 88.8 47.4
    C 84.8 50.4 79.7 52 73.4 52
    C 67.38 52 62.5 56.88 62.5 62.9
    C 62.5 68.92 67.38 73.8 73.4 73.8
    C 78 73.8 81.9 72.1 84.4 69.2
    C 80.5 78 74.8 84 63.1 84 Z
    """,[76.2,42,1.65]),
    Shape(3,"circle 73.4 62.9 7.5")
],[
    Ink(0xfff5df,[0xfffbee,0xfff5e1,0xffeacc],[20,3,77,101]),
    Ink(0xe84a12,[0xff7622,0xf4490c,0xb12c0d],[26,14,45,83]),
    Ink(0x471c19,[0x6f2b1d,0x481e18,0x351413],[59,20,69,84]),
    Ink(0xf35211,[0xff8926,0xf03805],[72,55,76,70])
],0x873404,0.12,[0.94,2.45,0.93])

// B. The straight pocket opening follows x + y = 116.
// The curl returns down the same diagonal, with the back underneath it.
let fold=Logo("B","Fold",[
    Shape(1,"""
    M 17.5 84 Q 15.7 84 16.15 82.2
    C 17.15 78.2 21 76 27 76
    Q 22 72.5 21.2 66.1
    C 16.7 65.5 13.3 63.3 11.5 59.7
    Q 10.6 57.9 12.6 57.9
    L 14.3 57.9 Q 25.6 57.9 25.6 51.1
    Q 17.7 51.1 11.7 46.6
    Q 10.1 45.4 11.3 43.8
    C 16.1 37.4 20.4 32.5 27.1 31.2
    Q 29.2 23.5 36.2 20
    Q 38.6 18.8 38.6 21.5
    L 38.6 32.5
    C 38.6 44.5 51.8 46.1 58.8 58.7
    L 39.4 84 Z
    """),
    Shape(2,"""
    M 32 84 L 67.3 48.7
    C 71.9 44.1 74.1 39 74.1 33.1
    C 72.7 40.1 67.1 45.3 58.9 45.3
    C 49.9 45.3 43.1 38.6 43.1 30
    C 43.1 19.7 51.8 12.7 63.4 12.7
    C 78.4 12.7 89 24.5 89 42.2
    C 89 67.1 72.4 84 47 84 Z
    """),
    Shape(3,"""
    M 32 84 L 67.3 48.7
    Q 73.8 55.2 73.8 63.7
    C 73.8 76 62.5 84 47 84 Z
    """)
],[
    Ink(0x141529,[0x292c46,0x12152b,0x080919],[20,0,79,98]),
    Ink(0xf9f9ff,[0xffffff,0xf6f8ff,0xb3c0e3],[27,24,50,85]),
    Ink(0xffa209,[0xffdc44,0xffaf0e,0xf56305,0xbf4000],[55,12,74,81]),
    Ink(0xffde43,[0xffed85,0xffda40,0xffb807],[53,57,67,85])
],0x01000c,0.26,[-0.7,2.2,0.93])

// C. The two counters of the capital S become a tail and a folded back leg.
let swash=Logo("C","Swash",[
    Shape(1,"""
    M 70.4 85 L 39 85
    C 26.7 85 18.7 78.7 18.7 69.1
    C 18.7 62.2 23.9 57.8 30.8 57.8
    C 37.8 57.8 42.6 62.2 42.6 68.1
    C 42.6 71.4 40.9 74.4 38.2 76.3
    C 45.6 75.5 49.8 72.5 49.8 67.4
    C 49.8 61.8 45.6 58.9 35.1 55.75
    C 19.6 51.1 12 44.6 12 33.3
    C 12 20.6 22.5 11.7 36.1 11.7
    C 46.6 11.7 53.7 15.7 57.8 23.2
    C 55.2 23.1 51.6 22.4 47.6 22.4
    C 38.9 22.4 33.2 26.7 33.2 33.2
    C 33.2 39.2 37.6 42.7 48.8 45.5
    C 65.2 49.6 72 56.4 72 66.2
    C 72 72.4 68.3 76.6 61.4 78.7
    C 66.7 78.7 70.2 80.2 71.6 83
    Q 72.6 85 70.4 85 Z
    """),
    Shape(1,"""
    M 45.8 39.8 Q 53.8 36.6 53.8 28.4
    Q 53.8 26.4 55.6 27
    Q 64 29.8 66.8 35.1
    C 75.9 35.7 81.2 39.5 86.6 46.7
    Q 87.8 48.3 86.2 49.5
    Q 80.2 54 72.7 54
    Q 74.3 56.8 78.3 57.6
    Q 76.9 59.5 73.7 59.5
    C 70.4 49.6 60.6 43.5 45.8 39.8 Z
    """,[71.5,44.4,1.48]),
    Shape(2,"circle 82.4 68 6.8")
],[
    Ink(0x2439e6,[0x506bff,0x263dec,0x171cb1],[26,1,64,103]),
    Ink(0xffffff,[0xffffff,0xf8fcff,0xcddffe],[48,16,52,86]),
    Ink(0xffd431,[0xfff383,0xffbe09],[81,58,84,71])
],0x060769,0.21,[0.46,1.9,0.924])

// D. One flexing contour from the trailing hind foot past the shoulder.
let bound=Logo("D","Bound",[
    Shape(1,"""
    M 36 55
    C 30.1 49.1 10.5 50.8 10.5 33.2
    C 10.5 21.9 19.8 14 32.3 14
    C 43.6 14 51.7 21.5 51.7 31.5
    Q 51.7 36.3 49 40.5
    C 47.1 33.9 42.5 30.8 36.9 30.8
    C 32.2 30.8 29.5 33.4 29.5 36.9
    C 29.5 45 47.3 42.6 54.2 48.6
    L 42 55 Z
    """),
    Shape(2,"""
    M 9.5 80.7
    C 26.3 73.4 30.2 46.4 52.5 46.4
    Q 59.5 46.4 62.1 42.1
    L 59.7 32.1 Q 59.1 29.6 61.6 30.1
    Q 69.6 31.7 73.7 39.3
    C 80.2 40 85.1 43.6 89.6 49.6
    Q 90.5 50.8 89.3 51.7
    Q 82.5 56.8 73.8 56.8
    Q 76.1 63.3 87.7 69.1
    Q 75.7 73 62.4 63.3
    Q 53.3 70.5 38.4 70.5
    Q 41.4 59 51.3 54.2
    C 33.6 56.6 32.6 87.1 9.5 80.7 Z
    """,[76.7,47.9,1.55])
],[
    Ink(0x004236,[0x086453,0x00473b,0x002c28],[13,0,85,102]),
    Ink(0xaff449,[0xe3ff7f,0xb1f646,0x57c63c],[27,14,40,55]),
    Ink(0xfffee6,[0xfffff8,0xf8ffdf,0xc4f6b0],[51,33,60,83])
],0x001d14,0.26,[0.3,2.25,0.958])

// E. A disc cut along concentric arcs around the circular hiding place.
let roundel=Logo("E","Roundel",[
    Shape(1,"""
    M 50 87.5
    C 27.6 87.5 11.5 71.5 11.5 48
    C 11.5 28 25 12.3 42.8 12.3
    C 51.3 12.3 57.2 17.5 57.2 24.5
    C 57.2 31.7 51.5 36.6 43.8 36.6
    C 39.3 36.6 36 34.8 33.7 32
    C 30.4 36.9 27.6 43 27.6 52
    C 27.6 64.923 38.077 75.4 51 75.4
    C 63.13 75.4 73.06 66.3 74.3 54.4
    L 86.3 54.4 Q 88.3 54.4 88 56.2
    C 85 74.2 69 87.5 50 87.5 Z
    """),
    Shape(2,"""
    M 61.5 21 Q 61.5 18.9 63.5 19.9
    Q 71.1 23.7 73 32
    C 80 33.5 85.1 39 89 45.5
    Q 89.9 47 88.1 47.9
    Q 83.5 50.2 70 50.2 L 70 52
    C 70 62.49 61.49 71 51 71
    C 40.51 71 32 62.49 32 52
    C 32 47.2 33.7 42.8 36 39.5
    C 49.4 44.5 61.5 36.6 61.5 24.5 Z
    """,[51,52,8.45])
],[
    Ink(0xffd431,[0xffef8b,0xffdb40,0xffb318],[20,0,76,105]),
    Ink(0x2a3eed,[0x5a74ff,0x2d42ec,0x1822ac],[30,12,63,86]),
    Ink(0x13162e,[0x303458,0x131735,0x0a0c24],[56,11,67,70])
],0x8d5200,0.18,[-0.4,1.15,0.936])
let setOfIcons=[cache,fold,swash,bound,roundel]
