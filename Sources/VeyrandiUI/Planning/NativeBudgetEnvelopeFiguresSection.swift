#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        ) -> [EntityID<BudgetRule>: FigureTime] {
            guard let read = ledger.financialRead,
                let times = lifeFigures.block({ basis in
                    let rates = currency?.value?.activeRates ?? []
                    return Self.block(
                        figures.rows, times: basis.envelopes(plan, rows: figures.rows, at: (read, figures.today, rates))
                    )
                })
            else { return [:] }
            return Dictionary(zip(figures.rows.map(\.ruleID), times)) { first, _ in first }
        }

        static func block(
            _ rows: [NativeBudgetEnvelopeFigures], times: [EntityID<BudgetRule>: NativeBudgetTime]
        ) -> FigureBlock {
            FigureBlock(
                entries: rows.map {
                    NativeBudgetPaceText.margin(
                        times[$0.ruleID]?.left, money: $0.exactRemaining?.value, estimated: $0.isEstimated)
                })
        }

        var body: some View {
            if let figures {
                let times = rowTimes(figures)
                Section {
                    overSentence(figures.rows, times: times)
                    if !hidden, let worst = Self.mostOver(figures.rows, times: times) {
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
            _ rows: [NativeBudgetEnvelopeFigures], times: [EntityID<BudgetRule>: FigureTime]
        ) -> some View {
            if let worst = Self.mostOver(rows, times: times), let sentence = sentence(worst),
                let over = Self.over(worst, time: times[worst.ruleID], locale: locale)
            {
                SummarySentence(chip: sentence.chip, trailing: ".", size: .card) { chip in
                    let amount = Text(verbatim: over.shown).foregroundStyle(Color.primary)
                    return Text("Over by \(amount) in \(chip).", bundle: Bundle.veyrandiUI)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: Self.overLabel(worst, spoken: over.spoken, locale: locale)))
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

        private func status(_ row: NativeBudgetEnvelopeFigures, time: FigureTime?) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: NativeNameMask.name(row.name, hidden: hidden)).foregroundStyle(Color.primary)
                Group {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let remaining = row.remaining {
                        if let time {
                            let text = NativeBudgetPaceText.status(time, over: time.hours.isNegative, locale: locale)
                            Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                        } else {
                            let text = Self.moneyStatus(row, remaining: remaining, locale: locale)
                            Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                        }
                    } else {
                        Text.shell("Unavailable")
                    }
                }
                .font(Font.allo(.subheadline)).monospacedDigit()
                .foregroundStyle(
                    row.isOver && !hidden
                        ? Lumen.overspend : Lumen.secondaryInk)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.envelope.row." + row.categoryID.rawValue.uuidString)
        }

        static func over(
            _ row: NativeBudgetEnvelopeFigures, time: FigureTime?, locale: Locale
        ) -> (shown: String, spoken: String)? {
            if let time { return (time.spoken, time.spoken) }
            return row.overAmount.map { phrase($0, estimated: row.isEstimated, locale: locale) }
        }

        static func overLabel(_ row: NativeBudgetEnvelopeFigures, spoken: String, locale: Locale) -> String {
            Localizer(locale: locale)("Over by \(spoken) in \(row.name).")
        }

        static func moneyStatus(
            _ row: NativeBudgetEnvelopeFigures, remaining: Money, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let money = row.isOver ? row.overAmount ?? remaining : remaining
            let amount = phrase(money, estimated: row.isEstimated, locale: locale)
            guard !row.isOver else { return (localizer("Over \(amount.shown)"), localizer("Over \(amount.spoken)")) }
            return (
                localizer("\(amount.shown) left"), localizer.sentence(localizer("\(amount.spoken) left"))
            )
        }

        private static func phrase(
            _ money: Money, estimated: Bool, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            return (
                (estimated ? "\u{2248}\u{00A0}" : "") + localizer.money(money),
                localizer.spokenMoney(money, estimated: estimated, phrase: true)
            )
        }

        static func mostOver(
            _ rows: [NativeBudgetEnvelopeFigures], times: [EntityID<BudgetRule>: FigureTime]
        ) -> NativeBudgetEnvelopeFigures? {
            let over = rows.filter(\.isOver).enumerated().sorted { first, second in
                guard let one = first.element.remaining, let two = second.element.remaining,
                    let difference = one.subtractingIfAvailable(two), !difference.isZero
                else { return first.offset < second.offset }
                return difference.isNegative
            }
            .map(\.element)
            let shown = over.compactMap { times[$0.ruleID] }
            guard shown.count == over.count else { return over.first }
            do {
                return try FigureRenderer.order(shown, magnitude: true).first.map { over[$0] }
            } catch {
                NativeFailureLog.record("envelope over order", error)
                return over.first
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
