import AppKit
if CommandLine.arguments.contains("--process") {
    sketchBoard()
    proofBoard()
    alternates()
}
var masters=[String:CGImage]()
for id in ids {
    let im=artwork(id)
    masters[id]=im
    save(id,im)
}
save("home-screen",paint(390,844,3){screen(0,masters)})
contact()
identity()
save("app-preview",application(1))
