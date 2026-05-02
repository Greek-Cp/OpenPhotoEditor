import SwiftUI

@main
struct OpenPhotoEditorApp: App {
    @StateObject private var state = EditorState()

    var body: some Scene {
        WindowGroup("OpenPhotoEditor") {
            EditorWindowView()
                .environmentObject(state)
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            AppCommands(state: state)
        }
    }
}
