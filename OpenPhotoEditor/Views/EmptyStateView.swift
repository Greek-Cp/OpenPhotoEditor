import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct EmptyStateView: View {
    @EnvironmentObject var state: EditorState
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 72, weight: .light))
                .foregroundStyle(.secondary)

            VStack(spacing: 6) {
                Text("OpenPhotoEditor")
                    .font(.system(size: 28, weight: .semibold))
                Text("Drop your photo here")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("or open from Finder")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }

            Button {
                openPanel()
            } label: {
                Label("Open Photo", systemImage: "folder")
                    .frame(minWidth: 160)
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("o", modifiers: .command)
        }
        .padding(48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    isTargeted ? Color.accentColor : Color.secondary.opacity(0.25),
                    style: StrokeStyle(lineWidth: 2, dash: [8, 6])
                )
                .padding(40)
        )
        .background(Color.clear)
        .onDrop(of: [.fileURL, .image], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
        .contentShape(Rectangle())
        .animation(.easeInOut(duration: 0.15), value: isTargeted)
    }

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

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            if let url {
                DispatchQueue.main.async {
                    _ = state.loadImage(from: url)
                }
            }
        }
        return true
    }
}
