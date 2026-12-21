import SwiftUI
import VeyrandiPresentation

extension View {
    func macCard(padding: CGFloat = Lumen.cardPadding) -> some View {
        self.padding(padding)
            .background(Lumen.card, in: .rect(cornerRadius: Lumen.cardRadius, style: .continuous))
            .overlay { LumenVeilEdge() }
    }
}

struct MacInspectorContent<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .labeledContentStyle(InspectorValue())
                .macCard()
                .padding()
        }
    }

    private struct InspectorValue: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                configuration.label.foregroundStyle(.secondary)
                Spacer(minLength: 0)
                configuration.content.multilineTextAlignment(.trailing)
            }
        }
    }
}

struct MacSheetPrivacy: ViewModifier {
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @Environment(\.amountsHidden) private var masked
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        let covered = locked || masked
        content
            .opacity(covered ? 0 : 1)
            .disabled(covered)
            .accessibilityHidden(covered)
            .overlay {
                if covered {
                    VStack(spacing: 12) {
                        Label("Content hidden", systemImage: "eye.slash")
                        Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(.background)
                }
            }
    }
}
