import SwiftUI

struct InspectorPanelView: View {
    @EnvironmentObject var state: EditorState

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header("Selection Mode")
            Picker("", selection: $state.effect.mode) {
                ForEach(EffectSettings.Mode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Divider()

            header("Blur Amount")
            Slider(value: $state.effect.blurAmount, in: 0...100, step: 1) {
                Text("Blur Amount")
            }
            Text("\(Int(state.effect.blurAmount)) px")
                .font(.caption)
                .foregroundStyle(.secondary)

            header("Feather")
            Slider(value: $state.effect.feather, in: 0...64, step: 1) {
                Text("Feather")
            }
            Text("\(Int(state.effect.feather)) px")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            VStack(spacing: 8) {
                Button {
                    state.applyEffect()
                } label: {
                    Label("Apply", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.return, modifiers: [])
                .disabled(!state.canApply)

                Button(role: .destructive) {
                    state.resetSelection()
                } label: {
                    Label("Reset Selection", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.large)
                .disabled(state.selection == nil)
            }

            Spacer(minLength: 0)

            hint
        }
        .padding(16)
        .frame(minWidth: 240, idealWidth: 260, maxWidth: 300)
        .background(.thinMaterial)
    }

    @ViewBuilder
    private func header(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.secondary)
            .tracking(0.5)
    }

    private var hint: some View {
        Text(hintText)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var hintText: String {
        switch state.activeTool {
        case .rectSelect:
            return "Drag on the canvas to draw a rectangle selection."
        case .polygonMask:
            return "Click to add points. Double-click or press Return to close the shape."
        case .pan:
            return "Drag to move the canvas. Hold Space in other tools to pan temporarily."
        case .editNode:
            return "Drag any node to reshape. Drag inside the shape to move it."
        }
    }
}
