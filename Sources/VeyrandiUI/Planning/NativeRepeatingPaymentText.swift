#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The words of a repeating payment. One owner keeps the Planning block and both sheets the same.
    struct NativeRepeatingPaymentText {
        let locale: Locale
        let hidden: Bool
        private var localizer: Localizer { Localizer(locale: locale) }

        /// A name can contain an amount, so hidden mode uses a neutral word, as for budgets and goals.
        func name(_ value: String) -> String {
            hidden ? localizer("Repeating payment") : value
        }

        func date(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(.dateTime.locale(locale).year().month().day())
        }

        func money(_ value: Money) -> String {
            hidden
                ? String(HeroFigure.parts(for: .hidden(value.currency), locale: locale).characters)
                : localizer.money(value)
        }

        /// An estimate says so next to its value, not only by a separate label.
        func amount(_ occurrence: NativeOccurrence) -> String {
            occurrence.isEstimate ? estimate(occurrence.amount) : money(occurrence.amount)
        }
        func estimate(_ value: Money) -> String {
            hidden ? money(value) : "≈\u{00A0}\(money(value))"
        }

        func status(_ status: NativeOccurrenceStatus) -> String {
            switch status {
            case .planned: localizer("Planned, not paid")
            case .remaining(let value): localizer("Remaining \(money(value))")
            case .approved: localizer("Approved")
            case .paid: localizer("Paid")
            case .skipped: localizer("Skipped")
            case .postponed(let from): localizer("Postponed from \(date(from))")
            case .overdue: localizer("Overdue")
            }
        }

        func symbol(_ status: NativeOccurrenceStatus) -> String {
            switch status {
            case .planned, .postponed: "calendar"
            case .remaining: "circle.lefthalf.filled"
            case .approved, .paid: "checkmark.circle"
            case .skipped: "forward.end"
            case .overdue: "exclamationmark.circle"
            }
        }

        func state(_ state: NativeRepeatingPaymentState) -> String {
            switch state {
            case .active: localizer("Active")
            case .pausedSince(let day): localizer("Paused since \(date(day))")
            case .paused(let day): localizer("Paused until \(date(day))")
            case .pausesFrom(let day): localizer("Pauses from \(date(day))")
            case .ending(let day): localizer("Ends after \(date(day))")
            case .ended(let day): localizer("Ended \(date(day))")
            }
        }

        func schedule(_ schedule: RecurrenceSchedule) -> String {
            switch schedule {
            case .weekly(1, _): localizer("Weekly")
            case .monthly(1, _): localizer("Monthly")
            case .yearly(1, _, _): localizer("Yearly")
            case .daily(1): localizer("Daily")
            case .daily(let days), .interval(let days): localizer("Every \(days) days")
            case .weekly(let every, _): localizer("Every \(every) weeks")
            case .monthly(let every, _): localizer("Every \(every) months")
            case .yearly(let every, _, _): localizer("Every \(every) years")
            }
        }
    }
#endif
