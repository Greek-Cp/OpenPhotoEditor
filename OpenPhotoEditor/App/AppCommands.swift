import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Menu bar commands that surface the core keyboard shortcuts from the plan.
struct AppCommands: Commands {
    @ObservedObject var state: EditorState

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open…") { openPanel() }
                .keyboardShortcut("o", modifiers: .command)

            Button("Export…") { exportPanel() }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(state.baseImage == nil)
        }

        CommandGroup(replacing: .undoRedo) {
            Button("Undo") { state.undo() }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!state.history.canUndo)

            Button("Redo") { state.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!state.history.canRedo)
        }

        CommandMenu("Tools") {
            ForEach(ToolMode.allCases) { tool in
                Button(tool.title) { state.activeTool = tool }
                    .keyboardShortcut(
                        KeyEquivalent(tool.shortcut ?? Character("\0")),
                        modifiers: []
                    )
            }
            Divider()
            Button("Cancel Selection") {
                state.resetSelection()
            }
            .keyboardShortcut(.escape, modifiers: [])
            .disabled(state.selection == nil)

            Button("Confirm Polygon") {
                if case .polygon(let pts, false) = state.selection, pts.count >= 3 {
                    state.selection = .polygon(points: pts, closed: true)
                    state.polygonInProgress = false
                }
            }
            .keyboardShortcut(.return, modifiers: [])
            .disabled({
                if case .polygon(let pts, false) = state.selection, pts.count >= 3 { return false }
                return true
            }())
        }

        CommandMenu("View") {
            Button("Zoom In")  { state.zoomIn()  }.keyboardShortcut("=", modifiers: .command)
            Button("Zoom Out") { state.zoomOut() }.keyboardShortcut("-", modifiers: .command)
            Button("Fit to Screen") { state.zoomToFit() }.keyboardShortcut("0", modifiers: .command)
        }
    }

    // MARK: - Panels

    private func openPanel() {
        let panel = NSOpenPanel()
        panel.title = "Open Photo"
        panel.allowedContentTypes = [.image, .png, .jpeg, .heic, .tiff, .bmp, .gif]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.begin { response in
            if response == .OK, let url = panel.url {
                _ = state.loadImage(from: url)
            }
        }
    }

    private func exportPanel() {
        guard let image = state.baseImage else { return }
        let suggested = state.sourceURL?.deletingPathExtension().lastPathComponent ?? "Edited"
        state.exporter.runExportPanel(
            image: image,
            suggestedName: suggested,
            initialFormat: .png,
            initialDirectory: state.sourceURL?.deletingLastPathComponent()
        )
    }
}
