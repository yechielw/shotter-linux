# Shotter for Linux

Shotter is a fast, precise screenshot and annotation tool built for Wayland. Its workflow and visual language are inspired by [Shottr for macOS](https://shottr.cc/), while the capture and windowing architecture is native to Linux.

The project is intentionally named **Shotter** to distinguish this independent Linux implementation from the original macOS application.

## What works

- Full-desktop capture through the Wayland screencopy protocol, with the secure XDG Screenshot portal as a cross-desktop fallback.
- Frozen area selection with one `wlr-layer-shell` overlay per monitor. Mixed scale factors and monitor placement stay compositor-owned.
- Full screen, area, repeat-area, delayed, and interactive window capture.
- A compact Shottr-style editor with crop/select, arrow, line, rectangle, oval, text, freehand, highlighter, spotlight, counter, ruler, color picker, pixelation, background-aware erase, and magnifier callout tools.
- Vector annotation undo/redo, selectable colors, line weights, filled shapes, curved hand-drawn arrows, zooming, panning, and pixel measurements.
- Real image crop, resize, pixelation, erase, gradient backdrop, rounded corners, and shadow rendering.
- Multi-capture side-by-side composition.
- Manual scrolling capture with automatic overlap detection and stitching.
- OCR through Tesseract, QR decoding through zbar, and pixel color sampling.
- Copy, automatic or explicit save, Save As, PNG/JPEG/WebP export, quick thumbnail, and drag-free pinned references.
- Pinned references use layer-shell's overlay layer, so they can stay over regular and fullscreen windows on supporting compositors.
- S3-compatible uploads using AWS SigV4 (AWS S3, Cloudflare R2, Backblaze, MinIO, Yandex, and compatible endpoints).
- Tray menu, settings, `shotter://` actions, and command-line capture commands.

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

## Global shortcuts

Wayland does not permit ordinary applications to grab arbitrary global keys. Bind Shotter's stable commands in your compositor's shortcut settings:

```text
shotter --capture-screen
shotter --capture-area
shotter --capture-window
shotter --repeat-area
shotter --ocr
```

For Hyprland, for example:

```ini
bind = SUPER SHIFT, S, exec, shotter --capture-area
bind = SUPER SHIFT, A, exec, shotter --capture-screen
```

Supported action URLs include `shotter://grab/fullscreen`, `shotter://grab/area`, `shotter://grab/repeat`, `shotter://grab/window`, and `shotter://ocr`.

## Wayland backends

Shotter first uses `grim`, which talks directly to the compositor's screencopy protocol and enables its frozen multi-output selector. This is the fastest path on wlroots compositors such as Hyprland, Sway, and River.

If screencopy is not exposed, Shotter asks `org.freedesktop.portal.Screenshot` for a compositor-approved capture. The portal path works on desktops such as KDE Plasma and GNOME, but the desktop may show its own security picker. That is a Wayland security boundary, not something an application can bypass.

Layer-shell is used only where its semantics are valuable: per-output capture overlays, scrolling controls, and pinned references. The editor remains a regular application window.

## Current parity boundary

This repository provides the complete native architecture and the core daily Shottr workflow. A few macOS-specific or service-specific details remain deliberately outside the 0.1 release: automatic input injection for scrolling (manual capture is implemented), Shortcuts/Raycast/Alfred integrations, Shottr Cloud, APCA/OKLCH contrast analysis, animated GIF export, and editable project-file persistence. See [docs/PARITY.md](docs/PARITY.md) for the detailed matrix.

## License and attribution

Shotter is an independent GPL-3.0-or-later project. It is not affiliated with or endorsed by Shottr. No Shottr code, icons, or bundled assets are included.
