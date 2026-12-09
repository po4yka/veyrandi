#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeWarrantyReminderSync: ViewModifier {
        let life: NativeLifeSession?
        let now: @Sendable () -> Date
        @Environment(\.scenePhase) private var scenePhase

        private struct Trigger: Equatable {
            let revision: Int?
            let today: FinancialDate?
            let active: Bool
        }

        func body(content: Content) -> some View {
            content.task(
                id: Trigger(
                    revision: life?.book?.revision, today: NativeFinancialDay.from(now()),
                    active: scenePhase == .active)
            ) {
                guard let today = NativeFinancialDay.from(now()) else { return }
                await life?.rescheduleReminders(today: today)
            }
        }
    }

    extension View {
        public func nativeWarrantyReminders(
            _ life: NativeLifeSession?, now: @escaping @Sendable () -> Date
        ) -> some View {
            modifier(NativeWarrantyReminderSync(life: life, now: now))
        }
    }
#endif
