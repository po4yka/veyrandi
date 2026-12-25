#if os(iOS)
    import SwiftUI

    struct NativeBudgetInputFooter: View {
        let showDone: Bool
        let retrying: Bool
        let saveUnavailable: Bool
        var reason: String?
        let done: () -> Void
        let save: () -> Void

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
                        .font(Font.allo(.body, weight: .medium)).shellTintInk()
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(saveUnavailable)
                .accessibilityHint(Text(verbatim: reason ?? ""))
                .accessibilityIdentifier("native.budget.save")
            }
            .padding()
        }
    }
#endif
