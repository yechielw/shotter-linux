# Shottr 1.9.1 editor audit — September 2026

Reference: user-supplied `Shottr-1.9.1.dmg`, SHA-256
`0bfd797dbcfec52a5e122b50062ad6b954847fe3b53d676c05ac4361f50ce5b3`.
Extracted using 7-Zip 26.02; the macOS executable was not run. Existing functional
glyphs remain sourced from its Assets.car (see `qml/assets/README.md`).

`Contents/Resources/Base.lproj/Main.storyboardc/MainMenu.nib` was decoded with
[MatrixEditor/nibarchive](https://github.com/MatrixEditor/nibarchive), revision
`93a64ecf6314b9cfec76cc4cb181e9ca20ceb35e`. This revealed actual `NSMenuItem`
labels, `NSKeyEquiv` values and modifier masks, not just guessed shortcuts.

| DMG command | Original binding | Linux binding |
|---|---|---|
| Arrow / Text / Rectangle | A / T / R | Same |
| Freehand Drawing / Magnifier / Highlighter | D / M / H | Same |
| Blur / Spotlight / Counter / Oval / Line | B / S / C / O / L | Same; C samples an existing selection |
| Copy Image / Save Image / Save Image As | Cmd+Shift+C / Cmd+S / Cmd+Shift+S | Ctrl equivalents |
| Pin to Screen / Upload Image / Print | Cmd+P / Cmd+E / Cmd+Shift+P | Ctrl equivalents |
| Open File / Open From Clipboard | Cmd+Shift+O / Cmd+Shift+V | Ctrl equivalents |
| Undo / Redo | Cmd+Z / Cmd+Shift+Z | Ctrl equivalents |
| Zoom To Fit / 100% / Selection | Cmd+1 / Cmd+0 / Cmd+2 | Ctrl equivalents |
| Selection Top Left / Bottom Right | Q / W | Same |

Other confirmed commands: Reset Crop, Rasterize (Merge) Image, Add Capture,
Snap to Objects, Snap to Similar Objects. The Linux editor exposes these, plus
explicit Extract Text and Extract QR Code entries in Edit and overflow menus.
The desktop menu row was subsequently removed at the user's request: those
command groups now live inside the toolbar overflow. The editor remains a
centered quarter-screen layer-shell surface, not a tiled desktop window.
The [official start guide](https://shottr.cc/kb/startguide/) confirms selection OCR
(Cmd+O) and adjustable annotation objects; the
[precision guide](https://shottr.cc/kb/precision) confirms selection nudge/resize,
corner zoom, color copying, and alternate zoom shortcuts.

## Regressions corrected

- Zoom-dependent export resolution and leaked selection handles.
- Incorrect Qt ellipse API usage and spotlight erasing earlier vector content.
- Missing object resize, text re-edit, live drawing preview and alignment snapping.
- Undo losing moves, styles, deletions and raster operations.
- Crop/resize/backdrop clearing vectors instead of transforming them.
- Add Capture dropping annotations and bypassing the append code path.
- OCR ignoring the editor selection; QR absent from thumbnail actions.
- Repeated CLI launches creating independent tray processes.
- Placeholder shortcut-recording controls that did not register anything.
- Save-name collisions within one second; resize without aspect-ratio locking.

## Limits of this audit

NIB metadata establishes menu structure and static shortcuts, not runtime behavior
or exact drawing algorithms. We have not run the macOS application side-by-side.
This pass does not establish pixel-perfect visual or complete functional parity.
Advanced text layout, bendable multi-style arrows, smart selection/erase, draggable
image overlays, GIF export, automatic scrolling, color contrast analysis and
project persistence remain gaps. See `PARITY.md`.

## Regression coverage

`ctest` runs C++ image-operation tests, QML rendering/history/window tests and an
isolated session-D-Bus CLI test. Rendering assertions check exact output sizes and
pixels at 50%, 100% and 200% zoom, selection exports, ellipse placement and
spotlight compositing. These complement, but do not replace, compositor testing.
