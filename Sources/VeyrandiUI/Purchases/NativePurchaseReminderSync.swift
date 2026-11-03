#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    public import VeyrandiCore

    /// Keeps the system purchase reminders in step with the accepted book and the purchase decisions.
    struct NativePurchaseReminderSync: ViewModifier {
        let ledger: NativeLedgerSession?
        let purchases: NativePurchaseSession?
        @Environment(\.scenePhase) private var scenePhase

        private struct Trigger: Equatable {
            let generation: Revision?
            let revision: Revision?
            let today: FinancialDate?
            let active: Bool
        }

        func body(content: Content) -> some View {
            content.task(
                id: Trigger(
                    generation: ledger?.book?.generation, revision: purchases?.book.revision,
                    today: NativeFinancialDay.current(nil), active: scenePhase == .active)
            ) {
                guard let book = ledger?.book, let today = NativeFinancialDay.current(nil) else { return }
                await purchases?.reschedule(ledger: book, today: today)
            }
        }
    }

    extension View {
        public func nativePurchaseReminders(
            ledger: NativeLedgerSession?, purchases: NativePurchaseSession?
        ) -> some View {
            modifier(NativePurchaseReminderSync(ledger: ledger, purchases: purchases))
        }
    }
#endif
