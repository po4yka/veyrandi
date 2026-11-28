#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordLifeTimeSection: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit

        private func sum(_ purposes: Set<ComponentPurpose>) -> Money? {
            Money.shownSum(event.components.filter { purposes.contains($0.purpose) }.map(\.amount))
        }

        private var cost: Money? { sum([.expense, .fee]) }

        private var received: Money? { cost == nil ? sum([.income, .interest]) : nil }

        var body: some View {
            if !hidden, let lifeTime {
                ForEach(event.components.filter { $0.purpose == .refund }, id: \.id) { component in
                    let result = try? lifeTime.refundValue(
                        component: component, on: event.dates.financialDate, refunds: ledger.lifeTimeRefunds)
                    switch result {
                    case .success?:
                        if lifeTimeUnit { Section { amountRow(component.amount, signed: true) } }
                    case .failure(let gap)?:
                        Section { gapRow(gap) }
                    case nil: EmptyView()
                    }
                }
            }
            if !hidden, lifeTimeUnit, let received, shownInTime(received) {
                Section { amountRow(received, signed: true) }
            } else if !hidden, let lifeTime, let cost {
                Section {
                    if lifeTimeUnit, let spent = cost.shownNegated { amountRow(spent, signed: true) }
                    switch lifeTime.outcome(of: cost, on: event.dates.financialDate) {
                    case .success(let value)?:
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
                    case .failure(let gap)?:
                        gapRow(gap)
                    case nil: EmptyView()
                    }
                }
            }
        }

        private func gapRow(_ gap: LifeTimeGap) -> some View {
            LabeledContent {
                Text(verbatim: reason(gap)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Time")
            }
            .accessibilityIdentifier("native.transaction.lifeTimeGap")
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
