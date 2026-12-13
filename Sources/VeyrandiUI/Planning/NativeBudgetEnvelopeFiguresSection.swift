#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetEnvelopeFiguresSection: View {
        let plan: BudgetPlan
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currency
        @Binding var cover: NativeBudgetCoverRoute?
        @Figures private var lifeFigures

        private var figures: (period: BudgetPeriod, rows: [NativeBudgetEnvelopeFigures], today: FinancialDate)? {
            guard plan.hasEnvelopes, plan.budget.metadata.state.isActive, let read = ledger.financialRead,
                let today = ledger.financialDay(referenceDate),
                let period = NativeBudgetEnvelopeAnalysis.currentPeriod(plan, today: today),
                let rows = NativeBudgetEnvelopeAnalysis.envelopesIfAvailable(
                    plan, period: period, read: read, cutoff: today, rates: currency?.value?.activeRates ?? [])
            else { return nil }
            return (period, rows, today)
        }

        private func rowTimes(
            _ figures: (period: BudgetPeriod, rows: [NativeBudgetEnvelopeFigures], today: FinancialDate)
        ) -> [EntityID<BudgetRule>: NativeBudgetTime] {
            guard let read = ledger.financialRead else { return [:] }
            var times: [EntityID<BudgetRule>: NativeBudgetTime] = [:]
            let block = lifeFigures.block { basis in
                times = NativeBudgetEnvelopeAnalysis.times(
                    plan, rows: figures.rows, at: (read, figures.today, currency?.value?.activeRates ?? []), in: basis)
                return Self.block(figures.rows, times: times)
            }
            return block == nil ? [:] : times
        }

        static func block(
            _ rows: [NativeBudgetEnvelopeFigures], times: [EntityID<BudgetRule>: NativeBudgetTime]
        ) -> FigureBlock {
            FigureBlock(
                entries: rows.map {
                    FigureEntry(hours: times[$0.ruleID]?.left, money: $0.exactRemaining?.value, as: .level)
                })
        }

        var body: some View {
            if let figures {
                let times = rowTimes(figures)
                Section {
                    overSentence(figures.rows, times: times)
                    if !hidden, let worst = mostOver(figures.rows) {
                        Button {
                            open(worst, figures)
                        } label: {
                            Label {
                                Text.shell("Cover overspend")
                            } icon: {
                                Image(systemName: "arrow.left.arrow.right")
                            }
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityLabel(Text.shell("Cover \(worst.name) overspend"))
                        .accessibilityIdentifier("native.budget.cover.overspend")
                    }
                    ForEach(figures.rows, id: \.ruleID) { row in
                        HStack(spacing: 12) {
                            NativeEntityMark(identity: identity(row))
                            status(row, time: times[row.ruleID]).frame(maxWidth: .infinity, alignment: .leading)
                            if !hidden, row.isOver {
                                Button {
                                    open(row, figures)
                                } label: {
                                    Text.shell("Cover").frame(minWidth: 44, minHeight: 44)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityLabel(Text.shell("Cover \(row.name) overspend"))
                                .accessibilityIdentifier("native.budget.cover." + row.categoryID.rawValue.uuidString)
                            }
                        }
                    }
                } header: {
                    Text.shell("Envelopes").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private func overSentence(
            _ rows: [NativeBudgetEnvelopeFigures], times: [EntityID<BudgetRule>: NativeBudgetTime]
        ) -> some View {
            if let worst = mostOver(rows), let sentence = sentence(worst) {
                let left = times[worst.ruleID]?.left
                let over = lifeFigures.text(
                    FigureEntry(
                        hours: NativeLifeTime.difference(.zero, left), money: ExactRational(sentence.over.amount),
                        as: .level))
                SummarySentence(chip: sentence.chip, trailing: ".", size: .card) { chip in
                    let amount = Text(verbatim: over?.spoken ?? Localizer(locale: locale).money(sentence.over))
                        .foregroundStyle(Color.primary)
                    return Text("Over by \(amount) in \(chip).", bundle: VeyrandiTypography.localizationBundle)
                }
                .accessibilityIdentifier("native.budget.sentence")
            }
        }

        private func stored(_ id: EntityID<VeyrandiCore.Category>) -> VeyrandiCore.Category? {
            ledger.book?.catalog.categories.first { $0.id == id }
        }

        private func identity(_ row: NativeBudgetEnvelopeFigures) -> NativeEntityIdentity {
            stored(row.categoryID).map(NativeEntityIdentity.of) ?? .uncategorized
        }

        private func sentence(_ row: NativeBudgetEnvelopeFigures) -> NativeBudgetOverSentence? {
            guard let over = row.overAmount else { return nil }
            return .init(
                categoryID: row.categoryID, name: row.name, icon: stored(row.categoryID)?.icon ?? .tag, over: over,
                color: OverviewColors.category(stored(row.categoryID)?.color), hidden: hidden)
        }

        private func status(_ row: NativeBudgetEnvelopeFigures, time: NativeBudgetTime?) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.name).foregroundStyle(Color.primary)
                Group {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let remaining = row.remaining {
                        let localizer = Localizer(locale: locale)
                        if let text = NativeBudgetPaceText.status(
                            time?.left, money: row.exactRemaining?.value, estimated: false, figures: lifeFigures)
                        {
                            Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                        } else if row.isOver, let over = row.overAmount {
                            Text.shell("Over \(localizer.money(over))")
                        } else {
                            Text.shell("\(localizer.money(remaining)) left")
                        }
                    } else {
                        Text.shell("Unavailable")
                    }
                }
                .font(.subheadline).monospacedDigit()
                .foregroundStyle(
                    row.isOver && !hidden
                        ? Color("OverviewNegative", bundle: .module) : Color("ShellSecondaryLabel", bundle: .module))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.envelope.row." + row.categoryID.rawValue.uuidString)
        }

        private func mostOver(_ rows: [NativeBudgetEnvelopeFigures]) -> NativeBudgetEnvelopeFigures? {
            rows.filter(\.isOver).min { first, second in
                guard let one = first.remaining, let two = second.remaining,
                    let difference = one.subtractingIfAvailable(two)
                else { return false }
                return difference.isNegative
            }
        }

        private func open(
            _ row: NativeBudgetEnvelopeFigures,
            _ figures: (period: BudgetPeriod, rows: [NativeBudgetEnvelopeFigures], today: FinancialDate)
        ) {
            cover = .init(
                input: .init(plan: plan, period: figures.period, destination: row.ruleID),
                suggested: NativeBudgetCoverPreparation.suggestedAmount(row), today: figures.today)
        }
    }

    struct NativeBudgetCoverRoute: Identifiable {
        let input: NativeBudgetCoverInput
        let suggested: Money?
        let today: FinancialDate
        var id: UUID { input.operationID }
    }
#endif
