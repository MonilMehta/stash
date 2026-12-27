# Tuck

Photograph something, check its name, then save a place and a more precise spot. Ask “where are my car keys?” or browse a place to find it again. Tuck keeps move history, reads text and dates from documents, and can remind you before something expires.

Photos, stickers and the SwiftData library stay on the iPhone. Search runs locally. Tuck also shares item names, locations and search terms with Spotlight.

On first launch, swipe through the welcome or tap Skip. Tap the question mark on Home to replay it. Opening an item from Spotlight or a reminder, or starting the camera from Shortcuts, goes straight to the requested screen.

## Run

Open `Tuck.xcodeproj` in Xcode 27 with the Metal compiler available. Select the Tuck scheme and an iPhone running iOS 26 or later. Run with ⌘R and test with ⌘U. For a physical iPhone, select your development team in Signing & Capabilities.

In Debug, add `-welcome` under Run → Arguments to force the welcome. Use `-seed` to fill an empty library with six examples and go straight to Home. Combine both flags to see the welcome with a seeded library.

Sample expiry dates are relative to launch so you can try “expiring soon”. On the simulator, tap the camera to try a sample or choose a photo. The bundled samples have prepared names and cutouts. Capturing the sample receipt uses the dates printed on it.

Run `swift scripts/GenerateAppIcon.swift` from the project root on macOS to regenerate the default, dark and tinted icons and the matching welcome tag.

This workspace also has a local build helper for the mounted Metal toolchain and iPhone 18 Pro simulator. It lives outside version control.

```sh
./.agents/build.sh build -quiet
./.agents/build.sh test -quiet
```

## Check on an iPhone

Use a real iPhone to assess camera focus, the flashlight, document scanning, subject lifting, haptics and animation performance. Try your own photos on a device with Apple Intelligence enabled to check generated names and location suggestions. Vision provides a fallback when the on-device model is unavailable. Check Siri, Spotlight and notification delivery on device too.
