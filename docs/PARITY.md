# Shottr parity matrix

This matrix tracks the public Shottr 1.9.1 site, start guide, documentation, and release notes reviewed in August 2026.

| Area | Status | Linux implementation |
|---|---|---|
| Screen / area / repeat / delayed capture | Implemented | Wayland screencopy; portal fallback |
| Any-window capture | Implemented | Native layer-shell `slurp -w` picker |
| Multi-monitor and mixed DPI | Implemented | Per-`QScreen` capture and layer surface |
| Frozen custom area selector | Implemented | Per-output frozen bitmap, guides, dimensions |
| Quick thumbnail | Implemented | Layer-shell preview with copy/save/edit/OCR/pin actions |
| Crop and pixel-accurate selection | Implemented | Resizable/movable source-coordinate selection, keyboard nudge/resize and crop |
| Arrow, line, rectangle, oval, text | Implemented | Reselectable/movable vector render model with live style editing and original outline/translucent/opaque/hand-drawn modes |
| Freehand, highlighter, spotlight, counter | Implemented | Vector Canvas tools |
| Ruler and color picker | Implemented | Pixel, darkest-near-pointer and average-selection sampling; HEX/RGB/HSL output |
| Pixelate and erase | Implemented | Destructive `QImage` operations |
| Beautiful backgrounds | Implemented | Two-color gradient, padding, corners, shadow |
| Resize | Implemented | Arbitrary high-quality raster resize |
| Combine screenshots | Implemented | Side-by-side Add Capture workflow |
| Scrolling capture | Implemented (manual) | Layer control plus overlap-aware stitching |
| Pin screenshot | Implemented | Layer-shell overlay surface |
| OCR / QR | Implemented | Tesseract and zbar |
| PNG / JPEG / WebP | Implemented | Qt image codecs |
| S3-compatible upload | Implemented | curl AWS SigV4 |
| Tray menu, settings, CLI and URL actions | Implemented | Qt tray and `shotter://` handler |
| Curved / hand-drawn arrow style | Implemented | Quadratic arrow path and style toggle |
| Object snapping | Partial | Setting and UI present; geometry snapping is next |
| Magnifier annotation | Implemented | Circular 2× sampled raster callout with configurable outline |
| Image overlays / before-after GIF | Partial | Side-by-side composition exists; draggable overlay/GIF export is next |
| Automatic scrolling input | Not implemented | Requires XDG RemoteDesktop/libei consent; manual flow avoids input injection |
| Smart monotone selection / text-only erase | Not implemented | Planned image-segmentation work |
| Contrast checker (WCAG/APCA/OKLCH) | Not implemented | Planned inspector extension |
| Editable project persistence | Not implemented | Planned JSON sidecar format |
| Shottr Cloud / macOS integrations | Not applicable | S3 and Linux CLI/URL actions replace these |
