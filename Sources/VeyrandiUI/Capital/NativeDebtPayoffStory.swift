#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDebtPayoffStory: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .largeTitle) private var glyph: CGFloat = 64
        @Environment(\.amountsHidden) private var hidden
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1
        let debtID: EntityID<Debt>
        @State private var scenario = false
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }

        var body: some View {
            LumenList {
                if let source {
                    if let payoff = source.payoff { story(payoff) } else { empty(source) }
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                }
            }
            .navigationTitle(Text.shell("Repayment plan")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.debt.story")
            .sheet(isPresented: $scenario) {
                if let today = NativeFinancialDay.current(referenceDate) {
                    NativeDebtPayoffForm(debtID: debtID, today: today)
                }
            }
        }

        @ViewBuilder private func empty(_ source: DebtPlan) -> some View {
            Section {
                cover {
                    Text.shell("Repayment plan")
                } caption: {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Debt") : source.debt.definition.name)
                }
                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section {
                paragraph(Text.shell("No repayment plan is saved for this debt."))
                scenarioButton(source)
            }
        }

        @ViewBuilder private func story(_ payoff: RetainedDebtPayoff) -> some View {
            Section {
                cover {
                    title(payoff)
                } caption: {
                    Text(
                        "Repayment plan · Planned · \(strategyName(payoff.strategy))",
                        bundle: VeyrandiTypography.localizationBundle)
                }
                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            if hidden {
                Section { paragraph(Text.shell("Amounts are hidden")) }
            } else {
                paragraphs(payoff)
                NativeDebtPayoffSchedule(payoff: payoff)
            }
            if let source { Section { scenarioButton(source) } }
        }

        @ViewBuilder private func title(_ payoff: RetainedDebtPayoff) -> some View {
            if payoff.completed, let last = payoff.rows.last {
                Text("Debt-free in \(month(last.date))", bundle: VeyrandiTypography.localizationBundle)
            } else {
                Text.shell("Debt remains after the plan")
            }
        }

        private func planTotal(_ payoff: RetainedDebtPayoff) -> Money? {
            do {
                return try payoff.rows.reduce(Money(.zero, currency: payoff.budget.currency)) {
                    try $0.adding($1.total)
                }
            } catch {
                NativeFailureLog.record("debt payoff story total", error)
                return nil
            }
        }

        @ViewBuilder private func paragraphs(_ payoff: RetainedDebtPayoff) -> some View {
            let money = Localizer(locale: locale)
            let total = planTotal(payoff)
            Section {
                if let total, let first = payoff.rows.first, let last = payoff.rows.last {
                    paragraph(
                        Text(
                            """
                            The plan pays \(money.money(total)) in \(payoff.spanMonths) months, \
                            from \(month(first.date)) to \(month(last.date)).
                            """,
                            bundle: VeyrandiTypography.localizationBundle))
                }
                if payoff.interest.isPositive {
                    paragraph(
                        Text(
                            "Interest adds ≈ \(money.money(payoff.interest)) to it.",
                            bundle: VeyrandiTypography.localizationBundle))
                } else {
                    paragraph(Text.shell("The plan adds no interest."))
                }
                paragraph(Text.shell(orderSentence(payoff.strategy)))
                if payoff.completed {
                    paragraph(Text.shell("No debt remains after the last payment."))
                } else {
                    paragraph(
                        Text(
                            "\(money.money(payoff.remaining)) remains after the plan ends.",
                            bundle: VeyrandiTypography.localizationBundle))
                }
                if let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                    !NativeDebtPayoffPreparation.isCurrent(payoff, read: read, cutoff: today)
                {
                    paragraph(
                        Text.shell("Your debts changed after this plan was saved. Run the scenario again to update it.")
                    )
                    .accessibilityIdentifier("native.debt.story.stale")
                }
            }
        }

        private func scenarioButton(_ source: DebtPlan) -> some View {
            Button {
                scenario = true
            } label: {
                Text.shell("Run a repayment scenario")
            }
            .buttonStyle(.actionCapsule).disabled(!source.debt.metadata.state.isActive)
            .accessibilityIdentifier("native.debt.story.scenario")
        }

        private func cover<Title: View, Caption: View>(
            @ViewBuilder title: () -> Title, @ViewBuilder caption: () -> Caption
        ) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "creditcard").font(.system(size: glyph)).foregroundStyle(.primary)
                    .accessibilityHidden(true)
                title().font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native.debt.story.title")
                caption().font(.subheadline).foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, minHeight: 188, alignment: .leading)
            .lumenCard(padding: 16)
            .accessibilityElement(children: .combine)
        }

        private func paragraph(_ text: Text) -> some View {
            text.tracking(VeyrandiTypography.tracking(.summary, scale: scale))
                .font(VeyrandiTypography.font(.summary)).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }

        private func month(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(
                Date.FormatStyle(date: .omitted, time: .omitted).month(.wide).year().locale(locale)) ?? ""
        }

        private func strategyName(_ value: RetainedDebtPayoffStrategy) -> String {
            let localizer = Localizer(locale: locale)
            return switch value {
            case .avalanche: localizer("Highest interest first")
            case .snowball: localizer("Smallest balance first")
            case .priority: localizer("Explicit priority")
            }
        }

        private func orderSentence(_ value: RetainedDebtPayoffStrategy) -> LocalizedStringKey {
            switch value {
            case .avalanche: "Each payment goes to the debt with the highest interest first."
            case .snowball: "Each payment goes to the smallest balance first."
            case .priority: "Each payment goes to the debt with the lowest priority number first."
            }
        }
    }
#endif
