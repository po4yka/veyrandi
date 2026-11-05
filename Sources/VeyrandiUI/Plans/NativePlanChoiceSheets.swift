#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Options side by side over one horizon. Choosing revises estimates after a confirmation and buys nothing.
    struct NativePlanComparisonSheet: View {
        let plan: NativePlan
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var months: Int
        @State private var choosing: EntityID<PlanVariant>?
        @State private var retry: NativeLifeRetry?

        init(plan: NativePlan) {
            self.plan = plan
            _months = State(initialValue: plan.horizonMonths)
        }

        private var current: NativePlan {
            var value = life?.book?.plans.first { $0.id == plan.id } ?? plan
            value.horizonMonths = months
            return value
        }

        private var result: NativePlanComparison? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let reporting = current.options.lazy.flatMap(\.costs).compactMap(\.price).first?.currency
                    ?? current.currency ?? currencySession?.value?.reportingCurrency
            else { return nil }
            return try? NativePlanComparison.compare(
                current, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        var body: some View {
            NavigationStack {
                List {
                    Section {
                        Stepper(value: $months, in: 1...120) {
                            Text.shell("Over \(months) months")
                        }
                        .accessibilityIdentifier("native.plan.compare.months")
                    } footer: {
                        Text.shell("Both options use this one period, currency and cost scope.")
                    }
                    if let result {
                        Section {
                            ForEach(result.rows) { row in
                                LabeledContent {
                                    if let total = row.total {
                                        NativePlanAmount(value: total)
                                    } else {
                                        Text.shell("Price not set")
                                    }
                                } label: {
                                    Text(verbatim: row.name)
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("native.plan.compare.row.\(row.name)")
                            }
                            if let difference = result.difference {
                                LabeledContent {
                                    NativePlanAmount(value: difference)
                                } label: {
                                    Text.shell("Difference")
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("native.plan.compare.difference")
                            }
                            if !result.complete {
                                Text.shell("Partial: a price or a rate is missing.")
                                    .foregroundStyle(.secondary)
                                    .accessibilityIdentifier("native.plan.compare.partial")
                            }
                        }
                        if !plan.archived {
                            Section {
                                ForEach(result.rows) { row in
                                    Button {
                                        choosing = row.id
                                    } label: {
                                        Text.shell("Choose \(row.name)")
                                    }
                                    .accessibilityIdentifier("native.plan.compare.choose.\(row.name)")
                                }
                            } footer: {
                                Text.shell("Choosing changes the estimate only. It makes no purchase.")
                            }
                        }
                    }
                }
                .navigationTitle(Text.shell("Compare options"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await close() }
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.plan.compare.done")
                    }
                }
                .confirmationDialog(
                    Text.shell("Choose this option?"),
                    isPresented: Binding(get: { choosing != nil }, set: { if !$0 { choosing = nil } })
                ) {
                    Button {
                        Task { await choose() }
                    } label: {
                        Text.shell("Choose")
                    }
                    .accessibilityIdentifier("native.plan.compare.confirm")
                }
                .nativeLifeWriteFailure($retry, session: life)
            }
        }

        /// Keeps the period the user compared over. It also prices the running costs of the plan.
        private func close() async {
            if months != plan.horizonMonths, let life {
                let value = months
                _ = await life.updatePlan(plan.id) { $0.horizonMonths = value }
            }
            dismiss()
        }

        private func choose() async {
            guard let life, let option = choosing else { return }
            let id = plan.id
            let value = months
            let now = Date()
            retry = await life.write { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                book.plans[index].horizonMonths = value
                book.plans[index] = try NativePlanComparison.choose(option, in: book.plans[index], at: now)
            }
            if retry == nil { dismiss() }
        }
    }

    /// A what-if over the plan. Save keeps its inputs; Apply revises the plan after a confirmation.
    struct NativePlanScenarioSheet: View {
        let plan: NativePlan
        let scenario: NativePlanScenario?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name: String
        @State private var months: Int
        @State private var floor: String
        @State private var dates: [EntityID<PaymentStage>: FinancialDate]
        @State private var option: EntityID<PlanVariant>?
        @State private var receipts: [NativePlanScenarioReceipt]
        @State private var receiptName = ""
        @State private var receiptAmount = ""
        @State private var receiptDay: Date = Date()
        @State private var message: LocalizedStringKey?
        @State private var applying = false
        @State private var removing = false

        init(plan: NativePlan, scenario: NativePlanScenario?, locale: Locale) {
            self.plan = plan
            self.scenario = scenario
            _name = State(initialValue: scenario?.name ?? "")
            _months = State(initialValue: scenario?.horizonMonths ?? 12)
            _floor = State(initialValue: scenario.map { NativePlanText.input($0.floor, locale: locale) } ?? "0")
            _dates = State(initialValue: scenario?.stageDates ?? [:])
            _option = State(initialValue: scenario?.option)
            _receipts = State(initialValue: scenario?.receipts ?? [])
        }

        private var reporting: Currency? { plan.currency ?? currencySession?.value?.reportingCurrency }

        private var draft: NativePlanScenario? {
            guard let reporting else { return nil }
            let money = (try? LocalizedMoneyInput.parse(floor, currency: reporting, locale: locale))
                ?? Money(.zero, currency: reporting)
            return .init(
                id: scenario?.id ?? .init(), name: name.isEmpty ? plan.name : name, horizonMonths: months, floor: money,
                stageDates: dates, option: option, receipts: receipts)
        }

        private var result: NativePlanScenarioResult? {
            guard let draft, let reporting, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate)
            else { return nil }
            return try? NativePlanScenarioRun.evaluate(
                draft, plan: plan, plans: life?.book?.plans ?? [plan], read: read, cutoff: today,
                rates: currencySession?.value?.activeRates ?? [], reporting: reporting)
        }

        var body: some View {
            NativePlanEditor(
                title: "Check if it fits", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && life?.isSaving == false, save: save
            ) {
                Section {
                    TextField(text: $name) { Text.shell("Name") }
                        .accessibilityIdentifier("native.plan.scenario.name")
                    Stepper(value: $months, in: 1...24) { Text.shell("Over \(months) months") }
                        .accessibilityIdentifier("native.plan.scenario.months")
                    TextField(text: $floor) { Text.shell("Lowest balance to keep") }
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityIdentifier("native.plan.scenario.floor")
                }
                stageSection
                optionSection
                receiptSection
                resultSection
                if scenario != nil { footerActions }
            }
        }

        @ViewBuilder private var stageSection: some View {
            if !plan.stages.isEmpty {
                Section {
                    ForEach(plan.stages) { stage in
                        DatePicker(selection: date(for: stage), displayedComponents: .date) {
                            Text(verbatim: stage.name)
                        }
                        .accessibilityIdentifier("native.plan.scenario.stage.\(stage.name)")
                    }
                } header: {
                    Text.shell("Payment dates")
                } footer: {
                    Text.shell("These dates change only this check.")
                }
            }
        }

        private func date(for stage: NativePlanStage) -> Binding<Date> {
            Binding(
                get: {
                    (dates[stage.id] ?? stage.dueDate).flatMap(NativeFinancialDay.display)
                        ?? referenceDate ?? Date()
                },
                set: { dates[stage.id] = NativeFinancialDay.from($0) })
        }

        @ViewBuilder private var optionSection: some View {
            if !plan.options.isEmpty {
                Section {
                    Picker(selection: $option) {
                        Text.shell("As planned").tag(EntityID<PlanVariant>?.none)
                        ForEach(plan.options) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    } label: {
                        Text.shell("Option")
                    }
                }
            }
        }

        private var receiptSection: some View {
            Section {
                ForEach(receipts) { receipt in
                    LabeledContent {
                        NativePlanAmount(value: receipt.amount)
                    } label: {
                        Text(verbatim: receipt.name)
                        if let day = receipt.date { Text(verbatim: NativePlanText.day(day, locale: locale)) }
                    }
                }
                .onDelete { receipts.remove(atOffsets: $0) }
                TextField(text: $receiptName) { Text.shell("Name") }
                    .accessibilityIdentifier("native.plan.scenario.receipt.name")
                TextField(text: $receiptAmount) { Text.shell("Amount") }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.plan.scenario.receipt.amount")
                DatePicker(selection: $receiptDay, displayedComponents: .date) { Text.shell("Date") }
                Button {
                    addReceipt()
                } label: {
                    Text.shell("Add expected money")
                }
                .accessibilityIdentifier("native.plan.scenario.receipt.add")
            } header: {
                Text.shell("Expected money")
            }
        }

        private func addReceipt() {
            guard let reporting, let trimmed = NativeLifeFormat.name(receiptName),
                let money = try? LocalizedMoneyInput.parse(receiptAmount, currency: reporting, locale: locale),
                money.amount > .zero
            else {
                message = "Enter a valid amount."
                return
            }
            message = nil
            receipts.append(.init(name: trimmed, amount: money, date: NativeFinancialDay.from(receiptDay)))
            receiptName = ""
            receiptAmount = ""
        }

        @ViewBuilder private var resultSection: some View {
            if let result {
                Section {
                    figure("Now", result.start, id: "start")
                    figure("Lowest balance", result.minimum, id: "minimum")
                    figure("At the end", result.end, id: "end")
                    if !result.shortfall.amount.isZero { figure("Below the floor by", result.shortfall, id: "shortfall") }
                    ForEach(result.points) { point in
                        LabeledContent {
                            NativePlanAmount(value: point.balance)
                        } label: {
                            Text(verbatim: NativePlanText.day(point.date, locale: locale))
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if !result.complete {
                        Text.shell("Partial: a date, a price, a balance, or a rate is missing.")
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.plan.scenario.partial")
                    }
                } header: {
                    Text.shell("Balance")
                } footer: {
                    Text.shell("This is an estimate from these inputs. It does not say that a purchase is safe.")
                }
            }
        }

        private func figure(_ title: LocalizedStringKey, _ value: Money, id: String) -> some View {
            LabeledContent {
                NativePlanAmount(value: value)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.scenario.\(id)")
        }

        private var footerActions: some View {
            Section {
                Button {
                    applying = true
                } label: {
                    Text.shell("Apply to the plan")
                }
                .accessibilityIdentifier("native.plan.scenario.apply")
                Button(role: .destructive) {
                    removing = true
                } label: {
                    Text.shell("Remove scenario")
                }
                .accessibilityIdentifier("native.plan.scenario.remove")
            }
            .confirmationDialog(Text.shell("Apply these dates and this option to the plan?"), isPresented: $applying) {
                Button {
                    Task { await apply() }
                } label: {
                    Text.shell("Apply to the plan")
                }
                .accessibilityIdentifier("native.plan.scenario.apply.confirm")
            }
            .confirmationDialog(Text.shell("Remove scenario"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task { await remove() }
                } label: {
                    Text.shell("Remove scenario")
                }
            }
        }

        private func parsedFloor() -> Bool {
            guard let reporting else { return false }
            return (try? LocalizedMoneyInput.parse(floor, currency: reporting, locale: locale)) != nil
        }

        private func save() async -> Bool {
            guard let life, let draft else { return false }
            guard NativeLifeFormat.name(name) != nil else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            guard parsedFloor() else {
                message = "Enter a valid amount."
                return false
            }
            message = nil
            return await life.updatePlan(plan.id) { plan in
                if let index = plan.scenarios.firstIndex(where: { $0.id == draft.id }) {
                    plan.scenarios[index] = draft
                } else {
                    plan.scenarios.append(draft)
                }
            }
        }

        private func apply() async {
            guard let life, let draft else { return }
            let applied = await life.updatePlan(plan.id) { plan in
                plan = try NativePlanScenarioRun.apply(draft, to: plan, at: Date())
            }
            if applied { dismiss() }
        }

        private func remove() async {
            guard let life, let id = scenario?.id else { return }
            let removed = await life.updatePlan(plan.id) { $0.scenarios.removeAll { $0.id == id } }
            if removed { dismiss() }
        }
    }
#endif
