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
            let course = NativeChargeCourse.value(plan, book: ledger.book, on: today)
            let next = course?.planned.first?.date
            let isStopped = [.paused, .ended, .archived, .deleted].contains(state)
            let schedule = plan.recurrence(on: today) ?? plan.recurrences.last
            NativePlanRow(
                identity: ledger.book.map { .subscription(plan.subscription, in: $0) } ?? .subscription(nil),
                course: course, stopped: isStopped, name: name,
                state: state == .active ? nil : NativeSubscriptionStateText.word(state, locale: locale),
                next: isStopped ? nil : next,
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
                NativePlanRange(low: low, high: high, today: today)
            } else if let target = charge?.target {
                NativePlanAmount(value: target, meaning: .cost, today: today)
            } else {
                Text.shell("Price not set").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct NativePlanRange: View {
        let low: Money
        let high: Money
        let today: FinancialDate

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 4) {
                    start
                    end
                }
                VStack(alignment: .leading, spacing: 0) {
                    start
                    end
                }
            }
        }

        private var start: some View {
            HStack(spacing: 4) {
                NativePlanAmount(value: low, meaning: .cost, today: today)
                Text(verbatim: "–")
            }
        }

        private var end: some View { NativePlanAmount(value: high, meaning: .cost, today: today) }
    }
#endif
