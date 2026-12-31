# Sleeve artwork

[Compare the original and all three variations](../contact.png). The top row shows each unmasked square at 356 px. The bottom row shows the same artwork at 60 px.

The editable masters are [E1](E1.svg), [E2](E2.svg) and [E3](E3.svg). Their PNG exports are opaque 1024 × 1024 squares with embedded sRGB profiles.

## Rebuild

With Node.js and Sharp available, run this from the repository root. The exports use Sharp 0.35.5 with librsvg 2.63.2.

```sh
node design/sleeve/source/render.cjs
```

The script reads the original from `design/stash/E.png` and writes all four exports in `design/sleeve/`. To render an individual SVG at a given size, pass an input, an output and a pixel width.

```sh
node design/sleeve/source/render.cjs design/sleeve/source/E1.svg design/sleeve/preview.png 60
```
