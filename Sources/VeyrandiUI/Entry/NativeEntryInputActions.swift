#if os(iOS)
    import SwiftUI

    struct NativeEntryInputActions: View {
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        let focused: Bool
        let editing: Bool
        let retrying: Bool
        let saveUnavailable: Bool
        let done: () -> Void
        let save: () -> Void

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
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
                        .font(.headline.weight(.bold))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(saveUnavailable)
                .accessibilityIdentifier("native.entry.save")
            }
            .padding()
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
                .accessibilityIdentifier("native.entry.save")
            }
        }
    }

    struct NativeEntryContextColumn: ViewModifier {
        @Environment(\.horizontalSizeClass) private var widthClass

        func body(content: Content) -> some View {
            if widthClass == .regular {
                content.frame(maxWidth: NativeReadableColumn.recordWidth * 0.6, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                content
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
