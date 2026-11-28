#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDebtDetail: View {
        private enum Route: Identifiable {
            case edit, repay, fee, rate, waiver, scenario
            case reverse(EntityID<DebtSettlement>)
            var id: String {
                switch self {
                case .edit: "edit"
                case .repay: "repay"
                case .fee: "fee"
                case .rate: "rate"
                case .waiver: "waiver"
                case .scenario: "scenario"
                case .reverse(let settlement): "reverse." + settlement.rawValue.uuidString
                }
            }
        }
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let debtID: EntityID<Debt>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var route: Route?
        @State private var timeline: NativeDebtPaymentTimeline?
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var position: DebtPosition? {
            guard let source, let read = ledger.financialRead, let cutoff = today else { return nil }
            do {
                let context = try FinancialCalculationContext(
                    basis: read.basis, cutoff: cutoff, reportingCurrency: source.debt.definition.principal.currency)
                let input = try source.calculation(events: read.ledger.events)
                return try DebtEngine.evaluate(input, context: context, currentBasis: read.basis).value
            } catch {
                NativeFailureLog.record("debt detail position", error)
                return nil
            }
        }
        private var isActive: Bool { source?.debt.metadata.state.isActive == true }

        var body: some View {
            LumenList {
                if let source {
                    timelineSection
                    summary(source)
                    if source.debt.definition.direction == .owed {
                        Section {
                            NavigationLink {
                                NativeDebtPayoffStory(debtID: debtID)
                            } label: {
                                Text.shell("Repayment plan").foregroundStyle(Color.primary)
                            }
                            .accessibilityIdentifier("native.debt.plan")
                        }
                    }
                    settlements(source)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                }
            }
            .navigationTitle(Text.shell("Personal debts")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { more }
            }
            .task(id: timelineKey) { timeline = currentTimeline }
            .sheet(item: $route) { sheet($0) }
        }

        private var timelineKey: String {
            "\(String(describing: ledger.financialRead?.basis)) \(String(describing: today))"
        }
        private var currentTimeline: NativeDebtPaymentTimeline? {
            guard let source, let read = ledger.financialRead, let today else { return nil }
            do {
                return try NativeDebtPaymentTimeline.evaluate(source, read: read, cutoff: today)
            } catch {
                NativeFailureLog.record("debt detail timeline", error)
                return nil
            }
        }

        private var more: some View {
            Menu {
                Button {
                    route = .edit
                } label: {
                    Text.shell("Edit")
                }
                .accessibilityIdentifier("native.debt.edit").nativeWriteControl()
                if source?.policy.accrual == .datedTerms {
                    Button {
                        route = .rate
                    } label: {
                        Text.shell("Change rate")
                    }
                    .accessibilityIdentifier("native.debt.action.rate")
                }
                Button {
                    route = .fee
                } label: {
                    Text.shell("Add fee")
                }
                .accessibilityIdentifier("native.debt.action.fee")
                Button {
                    route = .waiver
                } label: {
                    Text.shell("Waive amount")
                }
                .accessibilityIdentifier("native.debt.action.waiver")
                if source?.debt.definition.direction == .owed {
                    Button {
                        route = .scenario
                    } label: {
                        Text.shell("Run a repayment scenario")
                    }
                    .accessibilityIdentifier("native.debt.action.scenario")
                }
            } label: {
                Label {
                    Text.shell("More")
                } icon: {
                    Image(systemName: "ellipsis")
                }
            }
            .disabled(!isActive || source == nil).accessibilityIdentifier("native.debt.more").nativeWriteControl()
        }

        @ViewBuilder private var timelineSection: some View {
            if let timeline {
                let visible = timeline.steps.prefix(6)
                Section {
                    ForEach(visible, id: \.date) { step in
                        LabeledContent {
                            if hidden {
                                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                            } else {
                                Text(verbatim: Localizer(locale: locale).money(step.amount)).monospacedDigit()
                                    .foregroundStyle(Color.primary)
                            }
                        } label: {
                            if let day = NativeFinancialDay.display(step.date) {
                                Text(day, style: .date).foregroundStyle(Color.primary)
                            }
                        }
                        .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.next")
                    }
                    if timeline.steps.count > visible.count {
                        Text(
                            "\(timeline.steps.count - visible.count) more payments",
                            bundle: VeyrandiTypography.localizationBundle
                        )
                        .foregroundStyle(Color.primary).accessibilityIdentifier("native.debt.next.more")
                    }
                } header: {
                    Text.shell("Next payments").foregroundStyle(Color.primary)
                } footer: {
                    Text.shell(
                        timeline.clears
                            ? "Planned payments do not change the remaining amount."
                            : "The minimum payments do not clear this debt."
                    )
                    .foregroundStyle(Color.primary).accessibilityIdentifier("native.debt.next.note")
                }
            }
        }

        private func summary(_ source: DebtPlan) -> some View {
            Section {
                Text(verbatim: hidden ? Localizer(locale: locale)("Debt") : source.debt.definition.name)
                NativeDebtAmountRow("Remaining principal", exact: position?.principal, id: "native.debt.remaining")
                optional("Accrued interest", position?.interest, id: "native.debt.interest")
                optional("Debt fees", position?.fees, id: "native.debt.fees")
                optional("Overpayment credit", position?.overpayment, id: "native.debt.credit")
                basis(source)
                Button {
                    route = .repay
                } label: {
                    Text.shell("Record repayment")
                }
                .buttonStyle(.actionCapsule)
                .disabled(!isActive || position == nil)
                .accessibilityIdentifier("native.debt.repay").nativeWriteControl()
            }
        }

        @ViewBuilder private func optional(_ title: LocalizedStringKey, _ value: ExactQuantity?, id: String)
            -> some View
        {
            if hidden || value?.value.isZero != true {
                NativeDebtAmountRow(title, exact: value, id: id)
            }
        }

    }

    extension NativeDebtDetail {
        @ViewBuilder private func basis(_ source: DebtPlan) -> some View {
            if source.policy.accrual == .datedTerms, let today,
                let term = source.terms.first(where: {
                    $0.metadata.state.hasFinancialEffect && $0.effective.contains(today)
                })
            {
                NativeDebtRateRow(rate: term.annualRate)
            }
            if let minimum = source.repayment.minimum, minimum.isPositive {
                NativeDebtAmountRow("Minimum payment", minimum, id: "native.debt.minimumRow")
            }
            if let pause = source.repayment.pause, let first = NativeFinancialDay.display(pause.start),
                let last = NativeFinancialDay.display(pause.end)
            {
                LabeledContent {
                    Text(verbatim: format(first) + " – " + format(last)).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Payment pause").foregroundStyle(Color.primary)
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.pauseRow")
            }
            if let day = NativeFinancialDay.display(source.opened) {
                LabeledContent {
                    Text(day, style: .date).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Opened on").foregroundStyle(Color.primary)
                }
            }
        }

        private func format(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))
        }

        private func settlements(_ source: DebtPlan) -> some View {
            Section {
                ForEach(source.settlements, id: \.settlement.id) { value in
                    settlementRow(value)
                    if value.settlement.metadata.state.hasFinancialEffect {
                        Button {
                            route = .reverse(value.settlement.id)
                        } label: {
                            Text.shell("Reverse settlement").frame(minHeight: 44)
                        }
                        .disabled(!isActive || ledger.isSaving || ledger.isLoading)
                        .accessibilityIdentifier("native.debt.reverse.\(value.settlement.id.rawValue.uuidString)")
                        .nativeWriteControl()
                    }
                }
            } header: {
                Text.shell("Repayments").foregroundStyle(Color.primary)
            }
        }

        private func settlementTotal(_ amounts: DebtSettlementAmounts) -> Money? {
            do {
                return try amounts.principal.adding(amounts.interest).adding(amounts.fees)
            } catch {
                NativeFailureLog.record("debt detail settlement total", error)
                return nil
            }
        }

        private func editInput(_ source: DebtPlan) -> NativeDebtInput? {
            do {
                return try NativeDebtInput(editing: source)
            } catch {
                NativeFailureLog.record("debt detail edit input", error)
                return nil
            }
        }

        private func settlementRow(_ value: DatedDebtSettlement) -> some View {
            let amounts = value.settlement.amounts
            let total = settlementTotal(amounts)
            let reversed = !value.settlement.metadata.state.hasFinancialEffect
            return VStack(alignment: .leading, spacing: 4) {
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                    } else if let total {
                        Text(verbatim: Localizer(locale: locale).money(total)).monospacedDigit()
                            .foregroundStyle(Color.primary)
                    }
                } label: {
                    if let day = NativeFinancialDay.display(value.date) {
                        Text(day, style: .date).foregroundStyle(Color.primary)
                    }
                }
                if case .waiver = value.settlement.kind {
                    Text.shell("Waived").font(.subheadline).foregroundStyle(Color.primary)
                }
                if !hidden, let reason = value.reason { Text(verbatim: reason).font(.subheadline) }
                if reversed {
                    Text.shell("Reversed").font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
                    if !hidden, let reason = value.reversalReason { Text(verbatim: reason).font(.subheadline) }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.debt.settlement.\(value.settlement.id.rawValue.uuidString)")
        }

        @ViewBuilder private func sheet(_ route: Route) -> some View {
            if let source, let today {
                switch route {
                case .edit:
                    if let input = editInput(source) {
                        NativeDebtForm(input: input, locale: locale)
                    } else {
                        Text.shell("Unavailable").foregroundStyle(Color.primary)
                    }
                case .repay:
                    NativeDebtRepaymentForm(
                        input: .init(source: source, cutoff: today, timeZoneIdentifier: TimeZone.current.identifier),
                        locale: locale)
                case .fee: NativeDebtAdjustmentForm(kind: .fee, debtID: debtID, today: today)
                case .rate: NativeDebtAdjustmentForm(kind: .rate, debtID: debtID, today: today)
                case .waiver: NativeDebtSettlementChangeForm(kind: .waiver, debtID: debtID, today: today)
                case .reverse(let settlement):
                    NativeDebtSettlementChangeForm(kind: .reversal(settlement), debtID: debtID, today: today)
                case .scenario: NativeDebtPayoffForm(debtID: debtID, today: today)
                }
            } else {
                Text.shell("Unavailable").foregroundStyle(Color.primary)
            }
        }
    }
#endif
