#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionFacts: View {
        let plan: SubscriptionPlan
        let scope: String
        let calculation: FinancialCalculationResult<SubscriptionCostCalculation>?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: hidden ? "••••" : plan.subscription.name).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Name")
                }
                LabeledContent {
                    Text(verbatim: plan.reportingCurrency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Reporting currency")
                }
                LabeledContent {
                    localState.foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Local tracking state")
                }
                if let cutoff = calculation?.context.cutoff { date("Calculated for", cutoff) }
                dates("Forecast period", plan.horizon)
                if let value = calculation?.value {
                    quantity("Linked recorded charges", value.actual, id: "\(scope).actual")
                    quantity("Scheduled charges", value.scheduled.target, id: "\(scope).scheduled")
                    quantity(
                        "Normalized monthly cost", value.normalizedMonthly.target, id: "\(scope).normalized")
                    LabeledContent {
                        Text(value.scheduledDates.count, format: .number).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Scheduled dates")
                    }
                } else {
                    Text.shell("Subscription inputs are incomplete.")
                }
                if calculation?.gaps.isEmpty == false {
                    Text.shell("Some subscription costs are unknown. Check the dated terms and currency.")
                }
                Text.shell("Only explicitly linked records count as recorded charges.").font(Font.allo(.footnote))
                    .foregroundStyle(
                        Color.primary)
                Text.shell("Forecasts and declared access do not record a payment.").font(Font.allo(.footnote))
                    .foregroundStyle(
                        Color.primary)
            }
            Section {
                ForEach(plan.recurrences, id: \.terms.id) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        dates("Schedule applies", item.terms.effective)
                        schedule(item.terms.settings.schedule)
                        date("subscription.startDate", item.anchor)
                        LabeledContent {
                            Text(verbatim: item.terms.settings.clock.timeZoneIdentifier).foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Time zone")
                        }
                        LabeledContent {
                            Text.shell(item.terms.settings.missingDay == .skip ? "Skip missing day" : "Last valid day")
                                .foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Missing day")
                        }
                        if let hour = item.terms.settings.clock.hour, let minute = item.terms.settings.clock.minute {
                            LabeledContent {
                                Text(
                                    Date(timeIntervalSinceReferenceDate: TimeInterval(hour * 3600 + minute * 60)),
                                    format: .dateTime.hour().minute()
                                )
                                .environment(\.timeZone, .gmt).foregroundStyle(Color.primary)
                            } label: {
                                Text.shell("Local time")
                            }
                        }
                        if !item.terms.metadata.state.hasFinancialEffect { Text.shell("Superseded terms") }
                        ForEach(Array(item.terms.pauses.enumerated()), id: \.offset) { _, pause in
                            dates("Renewal pause", pause)
                        }
                    }
                }
            } header: {
                Text.shell("Schedule history").foregroundStyle(Color.primary)
            }
            Section {
                ForEach(plan.terms, id: \.id) { term in
                    VStack(alignment: .leading, spacing: 8) {
                        dates("Price applies", term.effective)
                        LabeledContent {
                            Text(verbatim: term.currency.code).foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Original charge currency")
                        }
                        LabeledContent {
                            Text(
                                verbatim: hidden
                                    ? "••••"
                                    : term.charge.target.map { Localizer(locale: locale).capitalAmount($0) }
                                        ?? Localizer(locale: locale)("Unknown")
                            )
                            .foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Charge amount")
                        }
                        if let low = term.charge.low, low != term.charge.target { estimate("Lowest", low) }
                        if let high = term.charge.high, high != term.charge.target { estimate("Highest", high) }
                        if !term.metadata.state.hasFinancialEffect { Text.shell("Superseded terms") }
                    }
                }
                ForEach(plan.access, id: \.id) { interval in
                    VStack(alignment: .leading, spacing: 8) {
                        accessKind(interval.kind)
                        dates("Free or prepaid time", interval.dates)
                    }
                }
            } header: {
                Text.shell("Price and access history").foregroundStyle(Color.primary)
            }
        }
        @ViewBuilder private var localState: some View {
            let day = calculation?.context.cutoff
            let state = day.map { NativeSubscriptionStatus.state(plan, on: $0) }
            if plan.subscription.metadata.state == .archived || state == .archived {
                Text.shell("Archived local tracking")
            } else if state == .paused {
                Text.shell("Renewals paused")
            } else if state == .ended || state == .deleted {
                Text.shell("Local tracking ended")
            } else {
                Text.shell("Local subscription tracking")
            }
        }
        private func quantity(_ label: LocalizedStringKey, _ value: ExactQuantity?, id: String) -> some View {
            LabeledContent {
                Text(
                    verbatim: hidden
                        ? "••••"
                        : value.flatMap { Localizer(locale: locale).capitalAmount($0) }
                            ?? Localizer(locale: locale)("Unknown")
                ).monospacedDigit().foregroundStyle(Color.primary)
            } label: {
                Text.shell(label)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        private func weekday(_ day: Int) -> String {
            var calendar = Calendar(identifier: .gregorian); calendar.locale = locale
            return calendar.weekdaySymbols[day % 7]
        }
        static func cycle(_ value: RecurrenceSchedule) -> BudgetCycle {
            switch value {
            case .daily(let count), .interval(let count): .days(count)
            case .weekly(let count, _): .weeks(count)
            case .monthly(let count, _): .months(count)
            case .yearly(let count, _, _): .years(count)
            }
        }
        private func schedule(_ value: RecurrenceSchedule) -> some View {
            let cycle = Self.cycle(value)
            return VStack(alignment: .leading) {
                LabeledContent {
                    NativeBudgetCycleLabel(cycle: cycle).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Repeat every")
                }
                switch value {
                case .weekly(_, let days):
                    LabeledContent {
                        Text(verbatim: days.sorted().map { weekday($0) }.listed(in: locale)).foregroundStyle(
                            Color.primary)
                    } label: {
                        Text.shell("Weekdays")
                    }
                case .monthly(_, let day):
                    LabeledContent {
                        Text(day, format: .number).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Day of month")
                    }
                case .yearly(_, let month, let day):
                    LabeledContent {
                        Text(month, format: .number).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Month")
                    }
                    LabeledContent {
                        Text(day, format: .number).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Day of month")
                    }
                default: EmptyView()
                }
            }
        }
    }
    extension NativeSubscriptionFacts {
        @ViewBuilder private func accessKind(_ value: ServiceIntervalKind) -> some View {
            switch value {
            case .trial: Text.shell("Trial")
            case .prepaid: Text.shell("Prepaid")
            case .active: Text.shell("Active")
            case .grace: Text.shell("Grace period")
            }
        }
        private func estimate(_ label: LocalizedStringKey, _ money: Money?) -> some View {
            LabeledContent {
                Text(
                    verbatim: hidden
                        ? "••••"
                        : money.map { Localizer(locale: locale).capitalAmount($0) }
                            ?? Localizer(locale: locale)("Unknown")
                )
                .foregroundStyle(Color.primary)
            } label: {
                Text.shell(label)
            }
        }
        private func date(_ label: LocalizedStringKey, _ day: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(verbatim: date.formatted(.dateTime.shown(in: locale).year().month().day())).foregroundStyle(
                        Color.primary)
                }
            } label: {
                Text.shell(label)
            }
        }
        private func dates(_ label: LocalizedStringKey, _ range: FinancialDateRange) -> some View {
            VStack(alignment: .leading) {
                date(label, range.start); date("Through", range.end)
            }
        }
    }
    struct NativeSubscriptionReviewClock: View {
        let review: ReviewedSubscriptionOwner
        var body: some View {
            LabeledContent {
                Text(verbatim: review.timeZoneIdentifier).foregroundStyle(Color.primary)
            } label: {
                Text.shell("Calculation time zone")
            }
        }
    }
#endif
