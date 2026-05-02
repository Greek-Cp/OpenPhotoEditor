import SwiftUI

struct ToolSidebarView: View {
    @EnvironmentObject var state: EditorState

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(ToolMode.allCases) { tool in
                ToolButton(tool: tool, isActive: state.activeTool == tool) {
                    state.activeTool = tool
                    if tool != .polygonMask, case .polygon(_, false) = state.selection {
                        // Abandon a half-drawn polygon when leaving the tool.
                        state.selection = nil
                        state.polygonInProgress = false
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .frame(minWidth: 72, idealWidth: 72, maxWidth: 88)
        .background(.thinMaterial)
    }
}

private struct ToolButton: View {
    let tool: ToolMode
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: tool.systemImage)
                    .font(.system(size: 18, weight: .regular))
                Text(tool.title)
                    .font(.system(size: 10))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundStyle(isActive ? Color.accentColor : Color.secondary)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? Color.accentColor.opacity(0.15) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tool.title)
    }
}
