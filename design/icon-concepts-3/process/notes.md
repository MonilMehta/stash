# Tuck icon studies

[Compare all five](../contact.png) at 100% zoom to see the lower row at 60 pixels. [Home Screen](../home-screen.png) shows the same marks in a simulated 3× iPhone layout.

## What carried over from the research

- [Things](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) keeps its blue box recognizable across appearances. In [A](../sheet-A.png), the T and the fold keep the same outlines in every mode. Mint illustrates a user-selected tint.
- [1Password](https://1password.com/blog/1password-brand-refresh) built a wider identity around one familiar detail, its keyhole. Tuck can use the yellow fold this way. The fold holds a corner of each photo in the [app preview](../app-preview.png).
- [Craft](https://www.craft.do/brand) distinguishes its symbol, wordmark and icon. Tuck’s lettering has its own initial with a narrower stem, so the crossbar fits over the u.
- [Apple’s app icon guidance](https://developer.apple.com/design/human-interface-guidelines/app-icons/) informed the simple silhouettes and square exports. Each master is an opaque 1024 × 1024 sRGB image. Only the presentations apply a Home Screen mask.

## What survived reduction

I tested [24 silhouettes](01-sketches.png) among the same everyday utilities. Sketch 09 looked like a person, 12 read as an L, 17 suggested a document editor and 24 looked like a payments app. The unbroken T in 01 lost its fold. The open diagonal in 07 stayed visible.

| Final | Sketch | [First comparisons](02-refinements.png) and [second pass](03-silhouettes.png) |
| --- | --- | --- |
| A · Slip | 07 | A1 left the clearest space under the stem. The two cuts rise one unit for every two across. About three pixels of cobalt remain at 60 px. |
| B · Sleeve | 18, 20 | B1’s tilted slip and B2’s recessed pull give the drawer a front and a back. |
| C · Spot | 14, 13 | Twin corners suggested a percentage sign. C6 leaves one circular seat and a visible gap around the item. |
| D · Loop | 08 | The plain lowercase letter felt close to Tumblr. D9 puts two diagonal folds into the woven strip. |
| E · Print | 15 | E4 gives the retaining corner its own color and separates the print from its mounting paper. |

The app preview uses the original bundled photographs and sample locations. It shows a proposed header, photo mounts and place captions. The review covered visual similarity on simulated screens. Device testing and trademark clearance remain separate steps.

The flat [symbol](../source/mark-A.svg) and [wordmark](../source/wordmark-A.svg) are editable paths for light backgrounds.

## Rebuild

Run `sh source/draw.sh --process` on macOS from this directory. The script uses Swift, Core Graphics, Core Text, and Image I/O. It reads the sample photographs from the app tree. All drawing output and build files stay here. Omit `--process` to skip the three study boards.
