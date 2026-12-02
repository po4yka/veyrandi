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

        var body: some View {
            if !hidden, let lifeTime,
                let record = record(using: lifeTime),
                !record.lines.isEmpty
            {
                Section {
                    ForEach(record.lines) { line in
                        switch line.time {
                        case .success(let value):
                            if lifeTimeUnit {
                                amountRow(line.amount, signed: true)
                            } else if !line.expense {
                                let text = Localizer(locale: locale).lifeTimeRow(
                                    value, cost: false, equivalent: line.income)
                                LabeledContent {
                                    Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                                } label: {
                                    Text.shell("Time")
                                }
                            }
                        case .failure(let gap):
                            if !line.expense { gapRow(gap) }
                        }
                    }
                    switch record.cost {
                    case .success(let value)?:
                        if !lifeTimeUnit {
                            LabeledContent {
                                Text(verbatim: Localizer(locale: locale).lifeOfYours(value)).monospacedDigit()
                            } label: {
                                Text.shell("Time")
                            }
                            .accessibilityIdentifier("native.transaction.lifeTime")
                        }
                        NativeLifeShareText(hours: value.hours)
                    case .failure(let gap)?: gapRow(gap)
                    case nil: EmptyView()
                    }
                } footer: {
                    if case .success(let value)? = record.cost, value.isMoreThanOneDay {
                        Text.shell("Was it worth the time?")
                            .foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("native.transaction.reflection")
                    }
                }
            }
        }

        private func record(using time: NativeLifeTime) -> NativeLifeTimeRecord? {
            do {
                return try NativeLifeTimeRecord(event: event, time: time, refunds: ledger.lifeTimeRefunds)
            } catch {
                NativeFailureLog.record("transaction detail time", error)
                return nil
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
