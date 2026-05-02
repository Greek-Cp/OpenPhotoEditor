import SwiftUI

struct EditorWindowView: View {
    @EnvironmentObject var state: EditorState

    var body: some View {
        VStack(spacing: 0) {
            ToolbarView()

            Divider()

            if state.hasImage {
                HStack(spacing: 0) {
                    ToolSidebarView()
                    Divider()
                    CanvasView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    Divider()
                    InspectorPanelView()
                }
            } else {
                EmptyStateView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 980, minHeight: 640)
    }
}
