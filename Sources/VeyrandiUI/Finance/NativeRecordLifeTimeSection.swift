#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordLifeTimeSection: View {
        let event: LedgerEvent
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit

        private func sum(_ purposes: Set<ComponentPurpose>) -> Money? {
            let parts = event.components.filter { purposes.contains($0.purpose) }.map(\.amount)
            guard let first = parts.first, parts.allSatisfy({ $0.currency == first.currency }) else { return nil }
            return try? parts.dropFirst().reduce(first) { try $0.adding($1) }
        }

        private var cost: Money? { sum([.expense, .fee]) }

        private var received: Money? { cost == nil ? sum([.income, .interest, .refund]) : nil }

        var body: some View {
            if !hidden, lifeTimeUnit, let received, shownInTime(received) {
                Section { amountRow(received, signed: true) }
            } else if !hidden, let lifeTime, let cost {
                Section {
                    if lifeTimeUnit, let spent = try? cost.negated() { amountRow(spent, signed: true) }
                    switch try? lifeTime.equivalent(of: cost, on: event.dates.financialDate) {
                    case .success(let equivalent)?:
                        if let value = try? NativeLifeTimeValue(hours: equivalent.hours) {
                            if !lifeTimeUnit {
                                LabeledContent {
                                    Text(verbatim: Localizer(locale: locale).lifeOfYours(value)).monospacedDigit()
                                } label: {
                                    Text.shell("Time")
                                }
                                .accessibilityIdentifier("native.transaction.lifeTime")
                            }
                            if value.isMoreThanOneDay {
                                Text.shell("Was it worth the time?")
                                    .accessibilityIdentifier("native.transaction.reflection")
                            }
                        }
                    case .failure(let gap)?:
                        LabeledContent {
                            Text(verbatim: reason(gap)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Time")
                        }
                        .accessibilityIdentifier("native.transaction.lifeTimeGap")
                    case nil: EmptyView()
                    }
                }
            }
        }

        private func shownInTime(_ money: Money) -> Bool {
            lifeTime?.value(of: money, on: event.dates.financialDate) != nil
        }

        private func amountRow(_ money: Money, signed: Bool) -> some View {
            LabeledContent {
                Text(verbatim: Localizer(locale: locale).money(money, signed: signed)).monospacedDigit()
            } label: {
                Text.shell("Amount")
            }
            .accessibilityIdentifier("native.transaction.amount")
        }

        private func reason(_ gap: LifeTimeGap) -> String {
            let text = Localizer(locale: locale)
            return switch gap {
            case .noBasis, .noTerms: text("The job has no pay terms on this date.")
            case .noReferenceHours: text("The pay terms on this date have no hours.")
            case .noNetPay: text("The net pay on this date is zero or less.")
            case .missingQuote(let pair, _):
                text("No exchange rate from \(pair.source.code) to \(pair.destination.code) on this date.")
            }
        }
    }
#endif
