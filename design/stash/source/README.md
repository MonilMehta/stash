# Stash artwork

[Compare the five icons](../contact.png) or [see Fold on a home screen](../sheet-A.png).

The square PNGs are opaque 1024 × 1024 sRGB masters. Only the preview boards apply an iPhone corner mask. The home screen is a drawn mockup. The neighboring icons, device frame and rendering helpers build on the earlier Tuck studies.

## Identity

- [Fold symbol](mark-A.svg)
- [Wordmark for light backgrounds](wordmark-A.svg)
- [Wordmark for dark backgrounds](wordmark-A-reversed.svg)
- [Default](../A.png), [dark](A-dark.png) and [mint tint study](A-tinted.png)

The lettering is outlined. The initial is slightly narrower than the standalone mark to fit the lowercase letters. The flat palette uses ink `#12162A`, white `#FFFFFF`, amber `#FF8C18` and yellow `#FFD33A`.

## Icon sources

| Concept | Square master | Vector |
| --- | --- | --- |
| A · Fold | [PNG](../A.png) | [SVG](A.svg) |
| B · Slot | [PNG](../B.png) | [SVG](B.svg) |
| C · Drawers | [PNG](../C.png) | [SVG](C.svg) |
| D · Hinge | [PNG](../D.png) | [SVG](D.svg) |
| E · Sleeve | [PNG](../E.png) | [SVG](E.svg) |

The SVGs use the same paths and gradient stops as the PNGs. Shadow blur can vary by SVG renderer. Use the PNGs as the color and lighting reference.

## Rebuild

Run `sh source/draw.sh` from `design/stash/` on macOS with the Xcode command line tools. It regenerates the images and SVGs here. The drawing uses AppKit and Core Graphics. No fonts need to be installed.

[Masters.swift](Masters.swift) defines the final paths on a 100-unit square. [Lettering.swift](Lettering.swift) draws the wordmark. [Boards.swift](Boards.swift) handles the presentations and reduces the 3072 px renders to 1024 px.

## Selection at 60 px

The [first pass](../process/01-sketches.png) pairs 36 sketches with silhouettes. The [second pass](../process/02-variations.png) tests how much of the tucked object to expose. The [color studies](../process/03-finishes.png) compare contrast and depth. The [last comparison](../process/04-details.png) isolates small changes to folds, corners, openings and overlaps.

The final set uses A1, B1, C1, D1 and E3 from the last comparison. A1 keeps a clear amber turn where the band enters the pocket. B1 has a visible gap around the blue tile. C1 repeats the same thumb cut twice. D1 seats the lid behind the left rim. E3 moves the opening to one side so the sleeve looks distinct from C.
