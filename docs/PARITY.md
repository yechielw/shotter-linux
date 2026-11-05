# Shottr parity matrix

Updated September 2026 against the supplied Shottr 1.9.1 DMG menu definitions and
official documentation. “Implemented” means a working local capability, not verified
one-to-one behavior or visual parity. See [DMG-AUDIT.md](DMG-AUDIT.md).

| Area | Status | Linux implementation |
|---|---|---|
| Screen / area / repeat / delayed capture | Implemented | Wayland screencopy; portal fallback |
| Any-window capture | Partial | Existing slurp path does not supply compositor window rectangles; not verified as true window selection |
| Multi-monitor and mixed DPI | Implemented | Per-`QScreen` capture and layer surface |
| Frozen custom area selector | Implemented | Per-output frozen bitmap, guides, dimensions |
| Quick thumbnail | Implemented | Layer-shell preview with copy/save/edit/OCR/pin actions |
| Crop and pixel-accurate selection | Implemented | Resizable/movable source-coordinate selection, keyboard nudge/resize and crop |
| Arrow, line, rectangle, oval, text | Partial | Reselect/move/resize, live styling and text re-edit; advanced arrow/text modes still incomplete |
| Undo / redo / Reset Crop | Implemented | Bounded source-image + annotation history, including moves, styles, deletion and raster edits |
| Native-resolution export | Implemented | Pixel-tested across zoom levels; UI handles/marquees excluded; region export in source coordinates |
| Rasterize / Print | Implemented | Clean artwork flattening and native Qt print dialog |
| Freehand, highlighter, spotlight, counter | Implemented | Vector Canvas tools |
| Ruler and color picker | Implemented | Pixel, darkest-near-pointer and average-selection sampling; HEX/RGB/HSL output |
| Pixelate and erase | Implemented | Destructive `QImage` operations |
| Beautiful backgrounds | Implemented | Two-color gradient, padding, corners, shadow |
| Resize | Implemented | Aspect lock and annotation coordinate transforms |
| Combine screenshots | Implemented | Side-by-side Add Capture workflow |
| Scrolling capture | Implemented (manual) | Layer control plus overlap-aware stitching |
| Pin screenshot | Implemented | Layer-shell overlay surface |
| OCR / QR | Implemented | Async Tesseract word-selection overlay, multi-language settings, selection-only text copy; zbar QR decoding; both honor editor region selection |
| PNG / JPEG / WebP | Implemented | Qt image codecs |
| S3-compatible upload | Implemented | curl AWS SigV4 |
| Tray menu, settings, CLI and URL actions | Implemented | Tray-first startup, session-D-Bus command routing, all named editor/capture actions exposed as flags |
| Editor window and Escape | Linux-specific | Centered quarter-screen layer-shell panel, no titlebar/menu row; Escape hides and retains document |
| Curved / hand-drawn arrow style | Implemented | Quadratic arrow path and style toggle |
| Object snapping | Partial | Edge/center alignment while dragging, same-type filter and Alt bypass; original snapping algorithm not reproduced |
| Magnifier annotation | Implemented | Circular 2× sampled raster callout with configurable outline |
| Image overlays / before-after GIF | Partial | Side-by-side composition exists; draggable overlay/GIF export is next |
| Automatic scrolling input | Not implemented | Requires XDG RemoteDesktop/libei consent; manual flow avoids input injection |
| Smart monotone selection / text-only erase | Not implemented | Planned image-segmentation work |
| Contrast checker (WCAG/APCA/OKLCH) | Not implemented | Planned inspector extension |
| Editable project persistence | Not implemented | Planned JSON sidecar format |
| Shottr Cloud / macOS integrations | Not applicable | S3 and Linux CLI/URL actions replace these |
