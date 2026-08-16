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
| Editor | layer-shell `top`, unanchored | Centered on the active/captured output, independent of compositor tiling and window rules |
| Settings | `xdg_toplevel` | Normal task-switching, sizing, and desktop behavior |
| Area selector | layer-shell `overlay`, all edges | Exactly one frozen input surface per output |
| Quick thumbnail | layer-shell `overlay`, bottom-right | Lightweight post-capture actions on the captured output |
| Scrolling controller | layer-shell `overlay`, bottom-right | Remains reachable while the underlying app scrolls |
| Pinned reference | layer-shell `overlay`, top-right | Reliable above-normal/fullscreen placement |

Layer surfaces use an exclusive zone of `-1`, so they never reserve desktop work area.

## Editor model

The base bitmap is immutable while vector annotations are being manipulated. QML Canvas stores annotation geometry in source-image coordinates, so zoom does not change measurements or stroke placement. Export grabs the exact image-stage item, flattening the bitmap and vectors together.

Destructive raster operations—crop, resize, pixelation, erase, and backdrop composition—run in C++ with `QImage`/`QPainter`, write a new cache image, and reset vector history.

## Scrolling stitcher

Manual scrolling capture takes a clean frame whenever the user presses **Capture Next**. Before each capture the controller surface is unmapped so it cannot appear in the image. The stitcher downsamples adjacent frames, samples four horizontal bands across possible overlaps, chooses the lowest mean RGB error, removes duplicate rows, and appends the new content. A configured height ceiling prevents accidental unbounded allocations.

## Security

- Portal capture remains compositor-mediated.
- S3 uploads use curl's SigV4 implementation and never place credentials in a shell command string. They are passed as process arguments.
- Version 0.1 stores upload settings using `QSettings`; use a restricted upload-only S3 key. A Secret Service/keyring backend is planned.
