#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanFormRoute: Identifiable {
        let id = UUID()
        let original: NativePlan?
        let purchase: Bool
        var copy: NativePlan?
        var saved: ((NativePlanUndo) -> Void)?
    }

    struct NativePlanUndoRow: View {
        @Binding var undo: NativePlanUndo?
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let value = undo, let book = life?.book,
                value.available(in: book.plans, current: ledger.financialRead?.basis)
            {
                Section {
                    HStack {
                        Text.shell("Plan saved")
                        Spacer()
                        Button {
                            Task { await restore(value) }
                        } label: {
                            Text.shell("Undo")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(life?.isSaving != false || ledger.isSaving || ledger.isLoading)
                        .accessibilityIdentifier("native.plan.undo")
                    }
                }
            }
        }

        func restore(_ value: NativePlanUndo) async {
            guard let life, !ledger.isSaving, !ledger.isLoading else { return }
            let restored = await life.update { book in
                try value.restore(in: &book.plans, current: ledger.financialRead?.basis, at: ledger.now())
            }
            if restored { undo = nil }
        }
    }
#endif
