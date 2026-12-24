#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @State private var reading: NativeDebtReading?
        @State private var before: NativeDebtStairs?
        @State private var turn = 0.0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Figures private var figures
        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var isActive: Bool { source?.debt.metadata.state.isActive == true }

        var body: some View {
            LumenList {
                if let source {
                    summary(source)
                    timelineSection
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
                    if !source.settlements.isEmpty { settlements(source) }
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                }
            }
            .navigationTitle(
                source.map { Text(verbatim: NativeNameMask.name($0.debt.definition.name, hidden: hidden)) }
                    ?? Text.shell("Debt")
            ).toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { more }
            }
            .onChange(of: readingKey, initial: true) { if route == nil { refresh() } }
            .sheet(item: $route, onDismiss: refresh) { sheet($0) }
        }

        private var readingKey: String {
            "\(String(describing: ledger.financialRead?.basis)) \(String(describing: today))"
        }

        private func refresh() {
            guard let source, let read = ledger.financialRead, let today else { reading = nil; return }
            let next = NativeDebtReading(source, read: read, cutoff: today)
            guard next != reading else { return }
            before = reading?.stairs
            guard before != nil, !reduceMotion else { reading = next; return }
            withAnimation(Motion.lumen) {
                reading = next; turn += 1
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
            if let timeline = reading?.timeline {
                let runs = timeline.runs
                Section {
                    ForEach(timeline.clears ? runs : Array(runs.prefix(1)), id: \.first) { run in
                        LabeledContent {
                            if hidden {
                                HiddenCapitalValue()
                            } else {
                                amount(run.amount, on: today)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: days(run, whole: timeline.clears)).foregroundStyle(Color.primary)
                                if timeline.clears, run.count > 1 {
                                    Text.shell("\(run.count) monthly payments")
                                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                                }
                            }
                        }
                        .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.next")
                    }
                } header: {
                    Text.shell("Next payments").foregroundStyle(Color.primary)
                } footer: {
                    Text.shell(
                        !timeline.clears
                            ? "The minimum payments do not clear this debt."
                            : source?.policy.accrual == .datedTerms
                                ? "The payments include interest. The debt changes only when you record a repayment."
                                : "The debt changes only when you record a repayment."
                    )
                    .foregroundStyle(Color.primary).accessibilityIdentifier("native.debt.next.note")
                }
            }
        }

        private func days(_ run: NativeDebtPaymentRun, whole: Bool) -> String {
            guard whole, run.count > 1, let range = FinancialDateRange.ifValid(start: run.first, end: run.last) else {
                return NativeFinancialDay.display(run.first).map(format) ?? ""
            }
            return OverviewPresentation.period(range, locale: locale)
        }

        @ViewBuilder private func summary(_ source: DebtPlan) -> some View {
            Section {
                NativeDebtLead(
                    direction: source.debt.definition.direction, reading: reading, old: before, turn: turn, today: today
                )
                Button {
                    route = .repay
                } label: {
                    Text.shell("Record repayment")
                }
                .buttonStyle(.actionCapsule)
                .disabled(!isActive || reading == nil)
                .accessibilityIdentifier("native.debt.repay").nativeWriteControl()
            }
            Section {
                optional("Accrued interest", reading?.position.interest, id: "native.debt.interest", as: .cost)
                optional("Debt fees", reading?.position.fees, id: "native.debt.fees", as: .cost)
                optional("Overpayment credit", reading?.position.overpayment, id: "native.debt.credit", as: .level)
                basis(source)
            }
        }

        @ViewBuilder private func optional(
            _ title: String.LocalizationValue, _ value: ExactQuantity?, id: String, as meaning: NativeFigure.Meaning
        ) -> some View {
            if hidden || value?.value.isZero != true {
                NativeDebtAmountRow(title, exact: value, id: id, on: today, as: meaning)
            }
        }

        fileprivate func amount(_ money: Money, on day: FinancialDate?) -> some View {
            let time = figures.text(money, on: day, as: .cost, estimated: false)
            return Text(verbatim: time?.shown ?? Localizer(locale: locale).money(money)).monospacedDigit()
                .foregroundStyle(Color.primary)
                .accessibilityLabel(Text(verbatim: time?.spoken ?? Localizer(locale: locale).money(money)))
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
                NativeDebtAmountRow("Minimum payment", minimum, id: "native.debt.minimumRow", on: today, as: .cost)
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
                    Text.shell("Debt date").foregroundStyle(Color.primary)
                }
            }
        }

        private func format(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).shown(in: locale))
        }

        private func settlements(_ source: DebtPlan) -> some View {
            Section {
                ForEach(source.settlements, id: \.settlement.id) { value in
                    VStack(alignment: .leading, spacing: 4) {
                        settlementRow(value)
                        if value.settlement.metadata.state.hasFinancialEffect {
                            Button {
                                route = .reverse(value.settlement.id)
                            } label: {
                                Label {
                                    Text.shell("Reverse entry")
                                } icon: {
                                    Image(systemName: "arrow.uturn.backward")
                                }
                                .labelStyle(.titleAndIcon).font(Font.allo(.subheadline))
                                .frame(minHeight: 44).contentShape(.rect)
                            }
                            .buttonStyle(.borderless)
                            .disabled(!isActive || ledger.isSaving || ledger.isLoading)
                            .accessibilityIdentifier("native.debt.reverse.\(value.settlement.id.rawValue.uuidString)")
                            .nativeWriteControl()
                        }
                    }
                }
            } header: {
                Text.shell("Repayments").foregroundStyle(Color.primary)
            }
        }

        private func settlementRow(_ value: DatedDebtSettlement) -> some View {
            let amounts = value.settlement.amounts
            let total = amounts.total
            let reversed = !value.settlement.metadata.state.hasFinancialEffect
            return VStack(alignment: .leading, spacing: 4) {
                LabeledContent {
                    if hidden {
                        HiddenCapitalValue()
                    } else if let total {
                        amount(total, on: value.date)
                    }
                } label: {
                    if let day = NativeFinancialDay.display(value.date) {
                        Text(day, style: .date).foregroundStyle(Color.primary)
                    }
                }
                if case .waiver = value.settlement.kind {
                    Text.shell("Debt waived").font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                }
                if !hidden, let reason = value.reason { Text(verbatim: reason).font(Font.allo(.subheadline)) }
                if reversed {
                    Text.shell("Reversed").font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(Color.primary)
                    if !hidden, let reason = value.reversalReason {
                        Text(verbatim: reason).font(Font.allo(.subheadline))
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.debt.settlement.\(value.settlement.id.rawValue.uuidString)")
        }

        @ViewBuilder private func sheet(_ route: Route) -> some View {
            if let source, let today {
                switch route {
                case .edit:
                    if let input = NativeDebtInput.value(editing: source) {
                        NativeDebtForm(input: input, locale: locale, now: ledger.now())
                    }
                case .repay:
                    NativeDebtRepaymentForm(
                        input: .init(source: source, cutoff: today, timeZoneIdentifier: TimeZone.current.identifier),
                        locale: locale)
                case .fee: NativeDebtAdjustmentForm(kind: .fee, debtID: debtID, today: today, now: ledger.now())
                case .rate: NativeDebtAdjustmentForm(kind: .rate, debtID: debtID, today: today, now: ledger.now())
                case .waiver:
                    NativeDebtSettlementChangeForm(kind: .waiver, debtID: debtID, today: today, now: ledger.now())
                case .reverse(let settlement):
                    NativeDebtSettlementChangeForm(
                        kind: .reversal(settlement), debtID: debtID, today: today, now: ledger.now())
                case .scenario: NativeDebtPayoffForm(debtID: debtID, today: today)
                }
            } else {
                Text.shell("Unavailable").foregroundStyle(Color.primary)
            }
        }
    }
    struct HiddenCapitalValue: View {
        var body: some View {
            Text(verbatim: "••••").foregroundStyle(Color.primary)
                .accessibilityLabel(Text.shell("Amounts are hidden"))
        }
    }
#endif
