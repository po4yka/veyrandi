#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionRow: View {
        let plan: SubscriptionPlan
        let name: String
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let state = NativeSubscriptionStatus.state(plan, on: today)
            let course = NativeChargeCourse.value(plan, on: today)
            let next = course?.planned.first?.date
            let schedule = plan.recurrence(on: today) ?? plan.recurrences.last
            NativePlanRow(
                identity: ledger.book.map { .subscription(plan.subscription, in: $0) } ?? .subscription(nil),
                course: course, stopped: state.group != .active, name: name,
                state: state == .active ? nil : NativeSubscriptionStateText.word(state, locale: locale),
                next: state.group == .active ? next : nil,
                schedule: textSize.isAccessibilitySize
                    ? nil
                    : schedule.map {
                        NativeRepeatingPaymentText(locale: locale, hidden: false).schedule($0.terms.settings.schedule)
                    }, today: today
            ) {
                NativeSubscriptionPrice(plan: plan, on: next ?? today, today: today)
            }
        }
    }

    struct NativeSubscriptionPrice: View {
        let plan: SubscriptionPlan
        let day: FinancialDate
        let today: FinancialDate

        init(plan: SubscriptionPlan, on day: FinancialDate, today: FinancialDate) {
            self.plan = plan; self.day = day; self.today = today
        }

        var body: some View {
            let charge =
                plan.terms(on: day)?.charge ?? plan.terms.last { $0.metadata.state.hasFinancialEffect }?.charge
            if let low = charge?.low, let high = charge?.high, low != high {
                HStack(spacing: 4) {
                    NativePlanAmount(value: low, meaning: .cost, today: today)
                    Text(verbatim: "–")
                    NativePlanAmount(value: high, meaning: .cost, today: today)
                }
            } else if let target = charge?.target {
                NativePlanAmount(value: target, meaning: .cost, today: today)
            } else {
                Text.shell("Price not set").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
