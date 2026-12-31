import AppKit
let args = CommandLine.arguments
let all = args.count==1
if all || args.contains("sketch") { sketchBoard() }
if all || args.contains("trials") { secondBoard() }
if all || args.contains("light") { lightBoard() }
if all || args.contains("detail") { polishBoard() }
if all || args.contains("masters") { exportIcons() }
if all || args.contains("boards") {
    let icons=letters.map{load($0+".png")}
    contactSheet(icons)
    brandSheet([icons[0],load("source/A-dark.png"),load("source/A-tinted.png")])
}
if all || args.contains("svg") { exportVectors() }
if args.contains("proof") { vectorProof() }
