#if os(iOS)
    import SwiftUI

    struct NativeBudgetInputFooter: View {
        let showDone: Bool
        let retrying: Bool
        let saveUnavailable: Bool
        /// Why Save is not available, read as the hint of Save.
        var reason: String?
        let done: () -> Void
        let save: () -> Void
        @Environment(\.nativePalette) private var palette

        var body: some View {
            VStack(alignment: .trailing, spacing: 8) {
                if showDone {
                    Button(action: done) {
                        Text.shell("Done")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.budget.inputDone")
                }
                Button(action: save) {
                    Text.shell(retrying ? "Retry original save" : "Save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(saveUnavailable)
                .accessibilityHint(Text(verbatim: reason ?? ""))
                .accessibilityIdentifier("native.budget.save")
            }
            .padding().background(.background)
        }
    }
#endif
