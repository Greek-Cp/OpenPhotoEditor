import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ToolbarView: View {
    @EnvironmentObject var state: EditorState

    var body: some View {
        HStack(spacing: 10) {
            ToolbarButton(label: "Open", system: "folder") { openPanel() }
                .keyboardShortcut("o", modifiers: .command)

            ToolbarButton(label: "Export", system: "square.and.arrow.up") { exportPanel() }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(state.baseImage == nil)

            Divider().frame(height: 18)

            ToolbarButton(label: "Undo", system: "arrow.uturn.backward") { state.undo() }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!state.history.canUndo)

            ToolbarButton(label: "Redo", system: "arrow.uturn.forward") { state.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!state.history.canRedo)

            Spacer()

            if state.hasImage {
                HStack(spacing: 4) {
                    ToolbarButton(label: "Zoom Out", system: "minus.magnifyingglass") { state.zoomOut() }
                    Button {
                        state.zoomToFit()
                    } label: {
                        Text("\(Int(state.zoom * 100))%")
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .frame(minWidth: 52)
                    }
                    .buttonStyle(.plain)
                    .help("Reset zoom")
                    ToolbarButton(label: "Zoom In", system: "plus.magnifyingglass") { state.zoomIn() }
                }
            }

            Spacer()

            Text(state.activeTool.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(Color.secondary.opacity(0.12))
                )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }

    // MARK: - Open / Export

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

private struct ToolbarButton: View {
    let label: String
    let system: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: system)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.primary)
        .help(label)
    }
}
