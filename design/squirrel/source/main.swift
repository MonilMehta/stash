import AppKit

let args=CommandLine.arguments.dropFirst()
if args.isEmpty || args.contains("process"){
    roughs(["sweep","profile","letter","fold"],"45 sketches     /     60 px","process/01-sketches")
    roughs(["tuning","poses","studies"],"Shape studies     /     60 px","process/02-shapes")
    colors()
}
if args.isEmpty || args.contains("boards"){
    let masters=setOfIcons.map{render($0,nil,$0.id)}
    contact(masters)
    sheet(masters[0])
}
if args.isEmpty || args.contains("svg"){vectors()}
