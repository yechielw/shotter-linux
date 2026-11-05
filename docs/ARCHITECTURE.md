# Architecture

## Capture pipeline

`AppController` chooses the best available capture path:

1. `grim` provides a zero-dialog, native Wayland screencopy path.
2. Area capture asks `grim` for one image per `QScreen`, then creates one LayerShellQt overlay on each corresponding output.
3. All overlays share one global logical selection. The backend intersects it with every output, maps each piece to physical pixels, and composes one result, preserving correctness across output boundaries and mixed-DPI layouts.
4. When screencopy is unavailable, the XDG Screenshot portal returns a compositor-authorized image URI.

The application never reads arbitrary windows through X11 compatibility APIs.

## Surface roles

| Surface | Wayland role | Reason |
|---|---|---|
| Editor | layer-shell `top`, unanchored | Centered quarter-screen panel, independent of compositor tiling; active/captured output |
| Settings | `xdg_toplevel` | Normal task-switching, sizing, and desktop behavior |
| Area selector | layer-shell `overlay`, all edges | Exactly one frozen input surface per output |
| Quick thumbnail | layer-shell `overlay`, bottom-right | Lightweight post-capture actions on the captured output |
| Scrolling controller | layer-shell `overlay`, bottom-right | Remains reachable while the underlying app scrolls |
| Pinned reference | layer-shell `overlay`, top-right | Reliable above-normal/fullscreen placement |

Layer surfaces use an exclusive zone of `-1`, so they never reserve desktop work area.

The editor requests half the output's logical width and height. Size is refreshed
on output/scaling changes. Ordinary reopening delegates output selection to the
compositor rather than relying on a potentially stale Wayland cursor position.
Only the icon toolbar is visible; editor menus live inside its overflow popup.

## Editor model

The base bitmap is immutable while vector annotations are being manipulated. Both
the artwork item and its Canvas are source-image-sized; only the display transform
changes during zoom. Export grabs the artwork at native image size. Selection
marquees, object handles, drawing previews and text-entry controls are sibling items
and cannot leak into exports. Region exports map display coordinates to source pixels.

Raster operations run in C++ with `QImage`/`QPainter` and write immutable cache
images. The editor's bounded history records image URLs, annotation geometry/styles,
and counter state. Crop, resize and backdrop transform existing annotations; undo
restores both raster and vector state. A new document emits `documentLoaded`, separate
from `currentImageChanged`, so raster edits no longer erase annotations or history.

## Command routing

`CommandServer` owns the session-bus service `cc.shotter.Shotter` and exports
`cc.shotter.Commands.execute` at `/Commands`. Every command-line action is validated
against one registry. Subsequent launches forward their request and exit. Capture
commands run in C++; editor actions reach the same QML dispatcher as editor menus.
The D-Bus reply acknowledges the request, not the eventual result of interactive
capture/OCR/export. The app does not install global shortcuts.

## Scrolling stitcher

Manual scrolling capture takes a clean frame whenever the user presses **Capture Next**. Before each capture the controller surface is unmapped so it cannot appear in the image. The stitcher downsamples adjacent frames, samples four horizontal bands across possible overlaps, chooses the lowest mean RGB error, removes duplicate rows, and appends the new content. A configured height ceiling prevents accidental unbounded allocations.

## Security

- Portal capture remains compositor-mediated.
- S3 uploads use curl's SigV4 implementation and never place credentials in a shell command string. They are passed as process arguments.
- Version 0.1 stores upload settings using `QSettings`; use a restricted upload-only S3 key. A Secret Service/keyring backend is planned.
