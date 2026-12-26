# Tuck

Photograph something, check its name, then save a place and a more precise spot. Ask “where are my car keys?” or browse a place to find it again. Tuck keeps move history, reads text and dates from documents, and can remind you before something expires.

Photos, stickers and the SwiftData library stay on the iPhone. Search runs locally. Tuck also shares item names, locations and search terms with Spotlight.

## Run

Open `Tuck.xcodeproj` in Xcode 27 with the Metal compiler available. Select the Tuck scheme and an iPhone running iOS 26 or later. Run with ⌘R and test with ⌘U. For a physical iPhone, select your development team in Signing & Capabilities.

In Debug, add `-seed` under Run → Arguments to fill an empty library with six examples. Their expiry dates are relative to launch so you can try “expiring soon”. On the simulator, tap the camera to try a sample or choose a photo. The bundled samples have prepared names and cutouts. Capturing the sample receipt uses the dates printed on it.

This workspace also has a local build helper for the mounted Metal toolchain and iPhone 18 Pro simulator. It lives outside version control.

```sh
./.agents/build.sh build -quiet
./.agents/build.sh test -quiet
```

## Check on an iPhone

Use a real iPhone to assess camera focus, the flashlight, document scanning, subject lifting, haptics and animation performance. Try your own photos on a device with Apple Intelligence enabled to check generated names and location suggestions. Vision provides a fallback when the on-device model is unavailable. Check Siri, Spotlight and notification delivery on device too.
