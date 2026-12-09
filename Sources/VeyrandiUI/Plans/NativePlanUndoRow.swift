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

    struct NativePlanUndo: Identifiable {
        let id = UUID()
        let planID: UUID
        let before: NativePlan?
    }

    struct NativePlanUndoRow: View {
        @Binding var undo: NativePlanUndo?
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let value = undo {
                Section {
                    HStack {
                        Text.shell("Plan saved")
                        Spacer()
                        Button {
                            Task { await restore(value) }
                        } label: {
                            Text.shell("Undo")
                        }
                        .disabled(life?.isSaving != false)
                        .accessibilityIdentifier("native.plan.undo")
                    }
                }
            }
        }

        func restore(_ value: NativePlanUndo) async {
            guard let life else { return }
            let restored = await life.update { book in
                if let before = value.before, let index = book.plans.firstIndex(where: { $0.id == value.planID }) {
                    var plan = before
                    plan.updatedAt = max(ledger.now(), book.plans[index].updatedAt)
                    book.plans[index] = plan
                } else {
                    book.plans.removeAll { $0.id == value.planID }
                }
            }
            if restored { undo = nil }
        }
    }
#endif
