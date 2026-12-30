#if os(iOS)
    import SwiftUI

    struct NativeEntryInputActions: View {
        @Environment(\.dynamicTypeSize) private var textSize
        let focused: Bool
        let editing: Bool
        let retrying: Bool
        let saveUnavailable: Bool
        var reason: LocalizedStringKey?
        let done: () -> Void
        let save: () -> Void

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            VStack(alignment: .leading, spacing: 8) {
                if saveUnavailable, let reason {
                    Text.shell(reason)
                        .font(Font.allo(.footnote))
                        .foregroundStyle(Color.primary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("native.entry.saveReason")
                }
                buttons(layout)
            }
            .padding(.horizontal)
            .padding(.vertical, focused ? 8 : 16)
        }

        private func buttons(_ layout: AnyLayout) -> some View {
            layout {
                if focused {
                    Button(action: done) {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel(Text.shell("Done"))
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.inputDone")
                }
                Button(action: save) {
                    Text.shell(retrying ? "Retry" : (editing ? "Save changes" : "Save"))
                        .font(Font.allo(.body, weight: .medium))
                        .shellTintInk()
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(saveUnavailable)
                .keyboardShortcut(.return, modifiers: .command)
                .accessibilityIdentifier("native.entry.save")
            }
        }

        var toolbarContent: some ToolbarContent {
            ToolbarItemGroup(placement: .confirmationAction) {
                Button(action: done) {
                    Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.entry.inputDone")
                Button(action: save) {
                    Text.shell(retrying ? "Retry" : (editing ? "Save changes" : "Save"))
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(saveUnavailable)
                .keyboardShortcut(.return, modifiers: .command)
                .accessibilityIdentifier("native.entry.save")
            }
        }
    }

    struct NativeEntryCompactLabeledContentStyle: LabeledContentStyle {
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize

        func makeBody(configuration: Configuration) -> some View {
            let stacked =
                verticalSizeClass != .compact && horizontalSizeClass == .compact
                && textSize.isAccessibilitySize
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            layout {
                configuration.label
                configuration.content
            }
        }
    }
#endif
