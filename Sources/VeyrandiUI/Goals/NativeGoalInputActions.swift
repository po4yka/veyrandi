#if os(iOS)
    import SwiftUI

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
            .padding(.horizontal, 16).padding(.vertical, 8)
            .lumenInputDock(focused)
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
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: 88, maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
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
