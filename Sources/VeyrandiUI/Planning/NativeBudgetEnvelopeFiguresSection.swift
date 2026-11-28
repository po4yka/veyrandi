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

        private var figures: (period: BudgetPeriod, rows: [NativeBudgetEnvelopeFigures], today: FinancialDate)? {
            guard plan.hasEnvelopes, plan.budget.metadata.state.isActive, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate),
                let period = NativeBudgetEnvelopeAnalysis.currentPeriod(plan, today: today)
            else { return nil }
            do {
                let rows = try NativeBudgetEnvelopeAnalysis.envelopes(
                    plan, period: period, read: read, cutoff: today, rates: currency?.value?.activeRates ?? [])
                return (period, rows, today)
            } catch {
                NativeFailureLog.record("budget envelope figures", error)
                return nil
            }
        }

        var body: some View {
            if let figures {
                Section {
                    if let sentence = mostOver(figures.rows).flatMap(sentence) {
                        SummarySentence(chip: sentence.chip, trailing: ".", size: .card) { chip in
                            let amount = Text(verbatim: Localizer(locale: locale).money(sentence.over))
                                .foregroundStyle(Color.primary)
                            return Text("Over by \(amount) in \(chip).", bundle: VeyrandiTypography.localizationBundle)
                        }
                        .accessibilityIdentifier("native.budget.sentence")
                    }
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
                            status(row).frame(maxWidth: .infinity, alignment: .leading)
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

        private func stored(_ id: EntityID<VeyrandiCore.Category>) -> VeyrandiCore.Category? {
            ledger.book?.catalog.categories.first { $0.id == id }
        }

        private func identity(_ row: NativeBudgetEnvelopeFigures) -> NativeEntityIdentity {
            stored(row.categoryID).map(NativeEntityIdentity.of) ?? .uncategorized
        }

        private func sentence(_ row: NativeBudgetEnvelopeFigures) -> NativeBudgetOverSentence? {
            guard let over = row.remaining?.negated() else { return nil }
            return .init(
                categoryID: row.categoryID, name: row.name, icon: stored(row.categoryID)?.icon ?? .tag, over: over,
                color: OverviewColors.category(stored(row.categoryID)?.color), hidden: hidden)
        }

        private func status(_ row: NativeBudgetEnvelopeFigures) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.name).foregroundStyle(Color.primary)
                Group {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let remaining = row.remaining {
                        let localizer = Localizer(locale: locale)
                        if row.isOver {
                            let over = remaining.negated()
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
                guard let one = first.remaining, let two = second.remaining else { return false }
                do {
                    return try one.subtracting(two).isNegative
                } catch {
                    return false
                }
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
