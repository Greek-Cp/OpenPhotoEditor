# OpenPhotoEditor

Native macOS photo editor focused on one job: **select an area, blur it (or blur everything else), export**. Built in Swift + SwiftUI + Core Image, following the MVP laid out in [`plan.md`](plan.md).

![screenshot placeholder](docs/screenshot.png)

## Features (MVP)

- Drag-and-drop or "Open Photo" to import an image
- Canvas with zoom / pan
- Two selection tools:
  - **Rectangle** — drag to draw; 8 handles to resize
  - **Polygon Mask** — click to add nodes, double-click or `Return` to close
- **Edit Nodes** tool to drag any handle, or drag inside the shape to move it
- Two effect modes: **Blur Selected** / **Blur Outside**
- Slider control for blur amount and feather (edge softness)
- Live preview while the selection is active
- Undo / Redo with `Cmd + Z` / `Shift + Cmd + Z`
- Export as PNG or JPG via a save panel

## Requirements

- macOS 13 Ventura or later
- Xcode 15+ (Swift 5.9)

## Build & Run

```bash
open OpenPhotoEditor.xcodeproj
```

Press `Cmd + R` in Xcode. Or from the command line:

```bash
xcodebuild -project OpenPhotoEditor.xcodeproj \
           -scheme OpenPhotoEditor \
           -configuration Debug \
           -destination 'platform=macOS' \
           build
```

The built `.app` lives under `~/Library/Developer/Xcode/DerivedData/…/Build/Products/Debug/OpenPhotoEditor.app`.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Open | `Cmd + O` |
| Export | `Cmd + E` |
| Undo | `Cmd + Z` |
| Redo | `Shift + Cmd + Z` |
| Zoom In / Out / Fit | `Cmd + =`, `Cmd + -`, `Cmd + 0` |
| Rectangle tool | `R` |
| Polygon tool | `P` |
| Pan tool | `H` |
| Edit Nodes tool | `E` |
| Cancel pending selection | `Esc` |
| Confirm polygon | `Return` |

## Architecture

```
OpenPhotoEditor/
├── App/                           Entry point + menu commands
│   ├── OpenPhotoEditorApp.swift
│   └── AppCommands.swift
├── Models/                        Plain state objects
│   ├── EditorState.swift          ObservableObject; the single store
│   ├── SelectionShape.swift       Rectangle / polygon model
│   ├── EffectSettings.swift
│   └── ToolMode.swift
├── Services/                      Business logic (no SwiftUI)
│   ├── HistoryController.swift    Undo / redo snapshots
│   ├── ImageProcessingService.swift  Core Image blur + mask pipeline
│   ├── SelectionController.swift  Pointer → selection mutations
│   └── ExportService.swift        Save panel + PNG / JPG encoding
├── Views/                         SwiftUI
│   ├── EditorWindowView.swift     Top-level layout
│   ├── ToolbarView.swift          Open / Export / Undo / Redo / Zoom
│   ├── ToolSidebarView.swift      Left tool list
│   ├── CanvasView.swift           Image viewer + gesture routing
│   ├── SelectionOverlayView.swift Outline + handles
│   ├── InspectorPanelView.swift   Mode / amount / feather / apply
│   └── EmptyStateView.swift       Drag-and-drop landing
└── Resources/Assets.xcassets      App icon + accent color
```

The `ImageProcessingService` is the interesting piece. It:

1. Rasterises the selection path into an 8-bit grayscale mask sized to the image.
2. Optionally Gaussian-blurs the mask for a feathered edge.
3. Applies `CIGaussianBlur` to the full source.
4. Combines the original + blurred versions through `CIBlendWithMask`.

For **Blur Outside**, the mask is inverted with `CIColorInvert` before blending.

## Roadmap (beyond MVP)

Per `plan.md`, the next phase is:

- Before/after preview toggle
- Multi-selection
- Project file persistence (serialise image + undo stack)
- Color grading, object removal, generative fill — deliberately excluded from the MVP

## License

MIT (add a LICENSE file if publishing).
