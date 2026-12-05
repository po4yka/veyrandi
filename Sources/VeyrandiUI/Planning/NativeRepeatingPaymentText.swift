#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRepeatingPaymentText {
        let locale: Locale
        let hidden: Bool
        var figures: FigureRenderer?
        var today: FinancialDate?
        private var localizer: Localizer { Localizer(locale: locale) }

        func name(_ value: String) -> String {
            hidden ? localizer("Repeating payment") : value
        }

        func date(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(.dateTime.locale(locale).year().month().day())
        }

        func money(_ value: Money, on day: FinancialDate? = nil) -> String {
            if hidden { return String(HeroFigure.parts(for: .hidden(value.currency), locale: locale).characters) }
            return figures?.text(value, on: day, as: .cost)?.shown ?? localizer.money(value)
        }

        func amount(_ occurrence: NativeOccurrence) -> String {
            occurrence.isEstimate ? estimate(occurrence.amount, on: today) : money(occurrence.amount, on: today)
        }
        func spoken(_ occurrence: NativeOccurrence) -> String {
            guard let time = figures?.text(occurrence.amount, on: today, as: .cost) else { return amount(occurrence) }
            return occurrence.isEstimate ? localizer("About \(time.spoken)") : time.spoken
        }

        func estimate(_ value: Money, on day: FinancialDate? = nil) -> String {
            hidden ? money(value) : "≈\u{00A0}\(money(value, on: day))"
        }

        func status(_ status: NativeOccurrenceStatus) -> String {
            switch status {
            case .planned: localizer("Planned, not paid")
            case .remaining(let value): localizer("Remaining \(money(value, on: today))")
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
