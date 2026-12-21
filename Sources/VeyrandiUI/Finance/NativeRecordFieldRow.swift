#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeRecordFieldRow: View {
        let title: LocalizedStringKey
        let value: String?
        let placeholder: LocalizedStringKey
        let identifier: String
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                HStack(spacing: 8) {
                    LabeledContent {
                        Group {
                            if let value { Text(verbatim: value) } else { Text.shell(placeholder) }
                        }
                        .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell(title)
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
