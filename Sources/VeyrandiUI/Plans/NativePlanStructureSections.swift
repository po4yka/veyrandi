#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One sheet of a plan page.
    enum NativePlanSheet: Identifiable {
        case cost(NativePlanCost?, option: EntityID<PlanVariant>?)
        case stage(NativePlanStage?, deposit: Bool)
        case option(NativePlanOption?)
        case funding
        case record(EntityID<PaymentStage>?, NativePlanPaymentRole)
        case status(NativePlanStatus)
        case comparison
        case scenario(NativePlanScenario?)

        var id: String {
            switch self {
            case .cost(let value, let option): "cost.\(String(describing: value?.id)).\(String(describing: option))"
            case .stage(let value, let deposit): "stage.\(String(describing: value?.id)).\(deposit)"
            case .option(let value): "option.\(String(describing: value?.id))"
            case .funding: "funding"
            case .record(let stage, let role): "record.\(String(describing: stage)).\(role.rawValue)"
            case .status(let status): "status.\(status.rawValue)"
            case .comparison: "comparison"
            case .scenario(let value): "scenario.\(String(describing: value?.id))"
            }
        }
    }

    /// The sections that show what a plan costs, when it is paid, how it is funded, and where it stands. Every
    /// figure comes from one evaluation of the Core plan engines. Nothing here moves money.
    struct NativePlanStructureSections: View {
        let plan: NativePlan
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var sheet: NativePlanSheet?
        @State private var retry: NativeLifeRetry?

        private var figures: NativePlanFigures? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let reporting = plan.currency ?? currencySession?.value?.reportingCurrency
            else { return nil }
            return try? NativePlanAnalysis.evaluate(
                plan, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        private var completion: NativePlanCompletion? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                return nil
            }
            return try? NativePlanLifecycle.completion(plan, read: read, cutoff: today)
        }

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            Group {
                if let figures { nextAction(figures) }
                costs(figures)
                stages(figures)
                if let figures { money(figures) }
                options
                scenarios
                lifecycle
            }
            .sheet(item: $sheet) { NativePlanSheetView(sheet: $0, plan: plan, figures: figures) }
            .nativeLifeWriteFailure($retry, session: life)
        }

        // MARK: Next action

        @ViewBuilder private func nextAction(_ figures: NativePlanFigures) -> some View {
            if let action = figures.nextAction {
                Section {
                    Group {
                        switch action {
                        case .finish: Text.shell("Finish the plan")
                        case .setPrice: Text.shell("Set a price")
                        case .pay(let stage, let day):
                            let date = NativePlanText.day(day, locale: locale)
                            if plan.stages.count > 1, let name = plan.stages.first(where: { $0.id == stage })?.name {
                                Text.shell("Pay \(name) on \(date)")
                            } else {
                                Text.shell("Pay on \(date)")
                            }
                        case .recordPayment: Text.shell("Record the payment")
                        case .allPaid: Text.shell("All paid")
                        }
                    }
                    .font(.headline)
                    .accessibilityIdentifier("native.plan.next")
                }
            }
        }

        // MARK: Costs

        private func costs(_ figures: NativePlanFigures?) -> some View {
            Section {
                if plan.usesStatedEstimate {
                    LabeledContent {
                        if let estimate = plan.estimate {
                            NativePlanAmount(value: estimate)
                        } else {
                            Text.shell("Price not set")
                        }
                    } label: {
                        Text.shell("Estimate")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.estimate")
                }
                ForEach(plan.costs) { costRow($0, figures: figures, option: nil) }
                if let chosen = plan.options.first(where: { $0.id == plan.selectedOption }) {
                    ForEach(chosen.costs) { costRow($0, figures: figures, option: chosen.id) }
                }
                if writable {
                    Button {
                        sheet = .cost(nil, option: nil)
                    } label: {
                        Text.shell("Add a cost")
                    }
                    .accessibilityIdentifier("native.plan.cost.add")
                }
                if let cost = figures?.cost, !plan.usesStatedEstimate || !plan.stages.isEmpty {
                    totals(cost)
                }
            } header: {
                Text.shell("Costs")
            } footer: {
                if plan.selectedCosts.contains(where: { $0.frequency != .once }) {
                    Text.shell("Monthly and yearly costs count over \(plan.horizonMonths) months.")
                }
            }
        }

        private func costRow(
            _ cost: NativePlanCost, figures: NativePlanFigures?, option: EntityID<PlanVariant>?
        ) -> some View {
            Button {
                sheet = .cost(cost, option: option)
            } label: {
                LabeledContent {
                    if cost.includedInPrice {
                        Text.shell("Included in price")
                    } else if let line = figures?.cost.lines[cost.id] {
                        NativePlanAmount(value: line)
                    } else if let price = cost.price {
                        NativePlanAmount(value: price)
                    } else {
                        Text.shell("Price not set")
                    }
                } label: {
                    Text(verbatim: cost.name)
                    Text(verbatim: details(cost))
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.cost.\(cost.name)")
        }

        private func details(_ cost: NativePlanCost) -> String {
            let bundle = VeyrandiTypography.localizationBundle
            func text(_ key: String) -> String {
                String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            }
            var parts = [text(NativePlanText.costKind(cost.kind))]
            if cost.quantity > 1 { parts.append("× \(cost.quantity)") }
            if cost.frequency != .once { parts.append(text(NativePlanText.frequency(cost.frequency))) }
            if !cost.required { parts.append(text("Optional")) }
            return parts.joined(separator: " · ")
        }

        @ViewBuilder private func totals(_ cost: NativePlanCostFigures) -> some View {
            if let value = cost.required { figure("Required", value, id: "required") }
            if let value = cost.optional { figure("Optional", value, id: "optional") }
            if let value = cost.refundable { figure("Refundable deposits", value, id: "refundable") }
            if let value = cost.cash { figure("Estimated", value, id: "estimated") }
            if !cost.complete {
                Text.shell("Partial: a price or a rate is missing.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.plan.partial")
            }
        }

        private func figure(_ title: LocalizedStringKey, _ value: Money, id: String) -> some View {
            LabeledContent {
                NativePlanAmount(value: value)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.figure.\(id)")
        }

        // MARK: Payment stages

        private func stages(_ figures: NativePlanFigures?) -> some View {
            Section {
                ForEach(plan.stages) { stage in
                    Button {
                        sheet = .stage(stage, deposit: stage.refundable)
                    } label: {
                        LabeledContent {
                            NativePlanAmount(value: stage.amount)
                        } label: {
                            Text(verbatim: stage.name)
                            Text(verbatim: stageDetails(stage, figures: figures))
                        }
                    }
                    .foregroundStyle(.primary)
                    .disabled(!writable)
                    .accessibilityIdentifier("native.plan.stage.\(stage.name)")
                    if let note = stage.bookingNote { Text(verbatim: note).foregroundStyle(.secondary) }
                    if stage.refundable, writable, figures?.paidByStage[stage.id] != nil {
                        Button {
                            sheet = .record(stage.id, .depositRetained)
                        } label: {
                            Text.shell("Part of the deposit was retained")
                        }
                        .accessibilityIdentifier("native.plan.stage.retained")
                        Button {
                            sheet = .record(stage.id, .depositReturned)
                        } label: {
                            Text.shell("The deposit came back")
                        }
                        .accessibilityIdentifier("native.plan.stage.returned")
                    }
                }
                if writable {
                    Button {
                        sheet = .stage(nil, deposit: false)
                    } label: {
                        Text.shell("Add a payment stage")
                    }
                    .accessibilityIdentifier("native.plan.stage.add")
                    Button {
                        sheet = .stage(nil, deposit: true)
                    } label: {
                        Text.shell("Add a deposit")
                    }
                    .accessibilityIdentifier("native.plan.deposit.add")
                }
                if let figures { stageNotes(figures) }
            } header: {
                Text.shell("Payment stages")
            }
        }

        private func stageDetails(_ stage: NativePlanStage, figures: NativePlanFigures?) -> String {
            let bundle = VeyrandiTypography.localizationBundle
            func text(_ key: String) -> String {
                String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            }
            var parts = [text(NativePlanText.stageKind(stage.kind))]
            if let due = stage.dueDate { parts.append(NativePlanText.day(due, locale: locale)) }
            if stage.refundable { parts.append(text("Refundable")) }
            if plan.waivedStages.contains(stage.id) { parts.append(text("Waived")) }
            if let paid = figures?.paidByStage[stage.id] {
                parts.append(text(paid.amount >= stage.amount.amount ? "Paid" : "Partly paid"))
            }
            return parts.joined(separator: " · ")
        }

        /// Live notes never block a save. A stage total above or below the estimate only informs.
        @ViewBuilder private func stageNotes(_ figures: NativePlanFigures) -> some View {
            if let total = try? plan.stages.dropFirst().reduce(plan.stages.first?.amount) { try $0?.adding($1.amount) },
                let cash = figures.cost.cash, total.currency == cash.currency
            {
                if total.amount > cash.amount {
                    Text.shell("The stages add up to more than the estimate.").foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.plan.stage.over")
                } else if total.amount < cash.amount {
                    Text.shell("Part of the estimate has no stage yet.").foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.plan.stage.rest")
                }
            }
            if let target = plan.targetDate,
                let late = plan.stages.first(where: { $0.dueDate.map { $0 > target } == true })
            {
                Text.shell("A payment is due after the event: \(late.name).").foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.plan.stage.late")
            }
        }

        // MARK: Money

        private func money(_ figures: NativePlanFigures) -> some View {
            Section {
                figure("Paid", figures.paid, id: "paid")
                if let still = figures.stillToPay { figure("Still to pay", still, id: "still") }
                figure("Assigned", figures.assigned, id: "assigned")
                if let shortage = figures.shortage, !shortage.amount.isZero {
                    figure("Shortage", shortage, id: "shortage")
                }
                if !figures.exposure.amount.isZero { figure("Refundable exposure", figures.exposure, id: "exposure") }
                if !figures.extra.amount.isZero {
                    figure("Held above the need", figures.extra, id: "extra")
                }
                if writable, plan.status != .cancelled, plan.status != .completed {
                    Button {
                        sheet = .funding
                    } label: {
                        Text.shell("Assign money")
                    }
                    .accessibilityIdentifier("native.plan.funding")
                    Button {
                        sheet = .record(nil, .payment)
                    } label: {
                        Text.shell("Record payment")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.record")
                }
            } footer: {
                Text.shell("Assigning money moves nothing. Expected income and credit are not counted.")
            }
        }

        // MARK: Options

        private var options: some View {
            Section {
                ForEach(plan.options) { option in
                    Button {
                        sheet = .option(option)
                    } label: {
                        LabeledContent {
                            if option.id == plan.selectedOption { Text.shell("Selected") }
                        } label: {
                            Text(verbatim: option.name)
                        }
                    }
                    .foregroundStyle(.primary)
                    .disabled(!writable)
                    .accessibilityIdentifier("native.plan.option.\(option.name)")
                }
                if writable {
                    Button {
                        sheet = .option(nil)
                    } label: {
                        Text.shell("Add an option")
                    }
                    .accessibilityIdentifier("native.plan.option.add")
                }
                if plan.options.count >= 2 {
                    Button {
                        sheet = .comparison
                    } label: {
                        Text.shell("Compare options")
                    }
                    .accessibilityIdentifier("native.plan.compare")
                }
            } header: {
                Text.shell("Options")
            }
        }

        // MARK: Scenarios

        private var scenarios: some View {
            Section {
                ForEach(plan.scenarios) { scenario in
                    Button {
                        sheet = .scenario(scenario)
                    } label: {
                        Text(verbatim: scenario.name)
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("native.plan.scenario.\(scenario.name)")
                }
                if writable {
                    Button {
                        sheet = .scenario(nil)
                    } label: {
                        Text.shell("Check if it fits")
                    }
                    .accessibilityIdentifier("native.plan.scenario.add")
                }
            } header: {
                Text.shell("Scenarios")
            }
        }

        // MARK: Lifecycle

        private var lifecycle: some View {
            Section {
                if writable {
                    switch plan.status {
                    case .draft, .active:
                        statusButton("Put on hold", .onHold, id: "hold")
                        completeButton
                        statusButton("Cancel plan", .cancelled, id: "cancel")
                    case .onHold:
                        statusButton("Resume", .active, id: "resume")
                        statusButton("Cancel plan", .cancelled, id: "cancel")
                    case .completed, .cancelled:
                        statusButton("Reopen", .active, id: "reopen")
                    }
                    ForEach(plan.selectedCosts.isEmpty ? [] : plan.selectedCosts.filter(\.required)) { cost in
                        Toggle(isOn: fulfilled(cost.id)) {
                            Text.shell("\(cost.name) delivered or done")
                        }
                        .accessibilityIdentifier("native.plan.fulfilled.\(cost.name)")
                    }
                    if plan.usesStatedEstimate {
                        Toggle(isOn: fulfilled(plan.statedCost)) { Text.shell("Delivered or done") }
                            .accessibilityIdentifier("native.plan.fulfilled.plan")
                    }
                    ForEach(plan.stages) { stage in
                        Toggle(isOn: waived(stage.id)) { Text.shell("Waive \(stage.name)") }
                            .accessibilityIdentifier("native.plan.waive.\(stage.name)")
                    }
                }
                ForEach(Array(plan.history.enumerated()), id: \.offset) { _, entry in
                    LabeledContent {
                        Text(verbatim: entry.at.formatted(.dateTime.day().month().year().locale(locale)))
                    } label: {
                        Text.shell(LocalizedStringKey(NativePlanText.status(entry.status)))
                        if let reason = entry.reason { Text(verbatim: reason) }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.history")
                }
            } header: {
                Text.shell("Progress")
            }
        }

        private func statusButton(_ title: LocalizedStringKey, _ status: NativePlanStatus, id: String) -> some View {
            Button {
                sheet = .status(status)
            } label: {
                Text.shell(title)
            }
            .accessibilityIdentifier("native.plan.status.\(id)")
        }

        @ViewBuilder private var completeButton: some View {
            let check = completion
            Button {
                Task { await complete() }
            } label: {
                Text.shell("Complete plan")
            }
            .disabled(check?.canComplete != true)
            .accessibilityIdentifier("native.plan.status.complete")
            if let check, !check.canComplete {
                Text.shell("Completion needs each required cost done and each required stage paid or waived.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.plan.status.blocked")
            }
        }

        private func complete() async {
            guard let life, let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate)
            else { return }
            let id = plan.id
            let now = Date()
            retry = await life.write { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                book.plans[index] = try NativePlanLifecycle.complete(book.plans[index], read: read, cutoff: today, at: now)
            }
        }

        private func fulfilled(_ cost: EntityID<CostComponent>) -> Binding<Bool> {
            Binding(
                get: { plan.fulfilledCosts.contains(cost) },
                set: { value in change { if value { $0.fulfilledCosts.insert(cost) } else { $0.fulfilledCosts.remove(cost) } } })
        }

        private func waived(_ stage: EntityID<PaymentStage>) -> Binding<Bool> {
            Binding(
                get: { plan.waivedStages.contains(stage) },
                set: { value in change { if value { $0.waivedStages.insert(stage) } else { $0.waivedStages.remove(stage) } } })
        }

        private func change(_ edit: @escaping @Sendable (inout NativePlan) -> Void) {
            guard let life else { return }
            let id = plan.id
            let now = Date()
            Task {
                retry = await life.write { book in
                    guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                        throw DomainValidationError.missingReference("plan")
                    }
                    var next = book.plans[index]
                    edit(&next)
                    next.updatedAt = max(now, next.createdAt)
                    book.plans[index] = next
                }
            }
        }
    }
#endif
