#if os(iOS)
    import SwiftUI

    /// Native completion for the two current Goal financial editors.
    struct NativeGoalInputActions: View {
        @Environment(\.nativePalette) private var palette
        let focused: Bool
        let retrying: Bool
        let saveUnavailable: Bool
        let identifier: String
        let done: () -> Void
        let save: () -> Void

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { actions }
                    .fixedSize(horizontal: focused, vertical: false)
                VStack(alignment: .trailing, spacing: 8) { actions }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, 16).padding(.vertical, 8).background(.background)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier + ".inputActions")
        }

        @ViewBuilder private var actions: some View {
            if focused {
                Button(action: done) { Text.shell("Done") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier(identifier + ".inputDone")
            }
            Button(action: save) {
                Text.shell(retrying ? "Retry original save" : "Save")
                    .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(saveUnavailable)
            .accessibilityIdentifier(identifier + ".save")
        }

        var toolbarContent: some ToolbarContent {
            ToolbarItemGroup(placement: .confirmationAction) {
                Button(action: done) {
                    Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(identifier + ".inputDone")
                Button(action: save) {
                    Text.shell(retrying ? "Retry original save" : "Save")
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(saveUnavailable)
                .accessibilityIdentifier(identifier + ".save")
            }
        }
    }
#endif
