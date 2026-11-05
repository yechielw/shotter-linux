# Shotter for Linux

Shotter is a fast, precise screenshot and annotation tool built for Wayland. Its workflow and visual language are inspired by [Shottr for macOS](https://shottr.cc/), while the capture and windowing architecture is native to Linux.

The project is intentionally named **Shotter** to distinguish this independent Linux implementation from the original macOS application.

## What works

- Active-output capture through the Wayland screencopy protocol, with the secure XDG Screenshot portal as a cross-desktop fallback. The editor follows the pointer/captured output.
- Frozen area selection with one `wlr-layer-shell` overlay per monitor. Mixed scale factors and monitor placement stay compositor-owned.
- Full screen, area, repeat-area, delayed, and interactive window capture.
- A compact Shottr-style editor with crop/select, arrow, line, rectangle, oval, text, freehand, highlighter, spotlight, counter, ruler, color picker, pixelation, background-aware erase, and magnifier callout tools.
- Reselectable, movable and resizable annotations, drawing previews, alignment snapping, text re-editing, and undo/redo across vector and raster edits. Outline/translucent/opaque/hand-drawn shape treatments, curved arrows, 2× magnifier callouts, zooming, panning, and pixel measurements.
- Real image crop, resize, pixelation, erase, gradient backdrop, rounded corners, and shadow rendering.
- Multi-capture side-by-side composition.
- Manual scrolling capture with automatic overlap detection and stitching.
- Selectable OCR overlay through Tesseract, QR decoding through zbar, pixel/text/average color sampling, and HEX/RGB/HSL clipboard formats.
- Copy, automatic or explicit save, Save As, PNG/JPEG/WebP export, quick thumbnail, and drag-free pinned references.
- Pinned references use layer-shell's overlay layer, so they can stay over regular and fullscreen windows on supporting compositors.
- S3-compatible uploads using AWS SigV4 (AWS S3, Cloudflare R2, Backblaze, MinIO, Yandex, and compatible endpoints).
- Tray menu, settings, `shotter://` actions, and single-instance command-line capture/editor commands.
- Tray-first startup: launching `shotter` starts minimized; reopen the editor or start a capture from the tray.

## Run it

```sh
nix run .
```

For a development shell and incremental build:

```sh
nix develop
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build
ctest --test-dir build --output-on-failure
./build/shotter
```

The flake supplies Qt 6, LayerShellQt, grim, slurp, Tesseract, zbar, and curl. The packaged executable defaults to the Wayland Qt platform plugin.

Extract Text (`Ctrl+O` or `--extract-text`) highlights recognized words over the image.
With Crop/Select (`V`), drag a rectangle first: the toolbar switches to selection
actions. Its recognition button offers **Extract Text from Selection** and
**Extract QR Code from Selection**. Right-click inside the marquee (or use
`Shift+F10` / `--selection-actions`) for the same menu, plus Copy and Crop.
Recognition processes only that rectangle, without permanently cropping the image.
Clear Selection returns to the drawing toolbar; right-drag and Space-drag still pan.
Drag across words/lines, Shift-click to extend, or double-click a line; `Ctrl+C` copies
only the selected text. `Ctrl+A` explicitly selects all text. Recognition itself never
changes the clipboard. Done (`--dismiss-ocr`) returns to annotation mode; Escape still
closes the editor. OCR highlights are not included in image exports.

Settings → Advanced → OCR languages supports multiple simultaneous languages
(for example English + Hebrew). The searchable checklist uses installed Tesseract
language packs; the Nix environment includes all languages. Existing single-language
preferences are retained. Recognition runs asynchronously and is cancelled if the
underlying image changes.

## Global shortcuts

Wayland does not permit ordinary applications to grab arbitrary global keys. Bind Shotter's stable commands in your compositor's shortcut settings:

```text
shotter --capture-screen
shotter --capture-area
shotter --capture-window
shotter --repeat-area
shotter --ocr
shotter --qr
shotter --scrolling-capture
shotter --capture-delayed
shotter --reopen
shotter --close
shotter --tool-arrow
shotter --extract-text
shotter --extract-qr
shotter --undo
shotter --list-actions
```

Each listed action has a `--name` flag and an equivalent `--action name` form.
Commands are delivered over the session D-Bus to the running tray instance;
they do not create a second editor or tray icon. `--ocr` / `--qr` capture a new
area, while `--extract-text` / `--extract-qr` process the editor selection (or the
whole image when there is no selection). Open an image with `shotter image.png`.
Use one action per invocation. No hotkeys are registered globally by the app.

Inside the editor, Escape hides the editor while retaining the image. Local
shortcuts follow the DMG menu definitions with Ctrl replacing Cmd: A/T/R/D/M/H/B/S/C/O/L
select the drawing tools, Ctrl+O extracts text, Ctrl+Shift+O opens a file,
Ctrl+Shift+V loads the clipboard, Ctrl+2 zooms to selection, and Q/W zoom to its
corners. C copies the average color when a region is selected; otherwise it
selects Counter. Hold Alt while dragging an object to temporarily bypass snapping.

For Hyprland, for example:

```ini
bind = SUPER SHIFT, S, exec, shotter --capture-area
bind = SUPER SHIFT, A, exec, shotter --capture-screen
```

Supported action URLs include `shotter://grab/fullscreen`, `shotter://grab/area`, `shotter://grab/repeat`, `shotter://grab/window`, and `shotter://ocr`.

## Wayland backends

Shotter first uses `grim`, which talks directly to the compositor's screencopy protocol and enables its frozen multi-output selector. This is the fastest path on wlroots compositors such as Hyprland, Sway, and River.

If screencopy is not exposed, Shotter asks `org.freedesktop.portal.Screenshot` for a compositor-approved capture. The portal path works on desktops such as KDE Plasma and GNOME, but the desktop may show its own security picker. That is a Wayland security boundary, not something an application can bypass.

The editor is a centered, unanchored layer-shell surface, not a tiling window.
It opens at half the output's logical width and half its height (one quarter of
the screen area), without reserving desktop space. The compositor selects the
active output on reopening; captures can select their specific output. There is
one icon toolbar, no titlebar or File/Edit/Draw/Zoom menu row. Additional editor
commands remain in the three-dot overflow menu. Settings use a normal window;
capture overlays, thumbnails, scrolling controls and pins also use layer shell.

## Current parity boundary

This is still not a one-to-one replacement. Core editing is improved, but smart
selection/text-only erase, advanced text/arrow styles, draggable image overlays,
GIF export, automatic scrolling, contrast analysis, and project persistence
remain incomplete. Window capture is also compositor-dependent. See
[docs/PARITY.md](docs/PARITY.md) and the [DMG audit](docs/DMG-AUDIT.md) for the
evidence and remaining gaps.

## License and attribution

Shotter is an independent GPL-3.0-or-later project. It is not affiliated with or endorsed by Shottr. No Shottr code is included. The functional UI glyphs under `qml/assets/icons` came from the user-supplied Shottr 1.9.1 DMG and are excluded from the source-code license; Shottr branding, application icons, and onboarding artwork are not bundled. See [qml/assets/README.md](qml/assets/README.md).
