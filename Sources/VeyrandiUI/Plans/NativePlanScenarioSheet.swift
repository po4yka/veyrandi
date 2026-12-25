#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanScenarioSheet: View {
        let plan: NativePlan
        let scenario: NativePlanScenario?
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeCurrencySession) var currencySession
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.locale) var locale
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State var name: String
        @State var months: Int
        @State var floor: NativePlanFloorInput
        @State var dates: [EntityID<PaymentStage>: FinancialDate]
        @State var option: EntityID<PlanVariant>?
        @State var receipts: [NativePlanScenarioReceipt]
        @State var receiptName = ""
        @State var receiptAmount = ""
        @State var receiptDay: Date?
        @State var message: LocalizedStringKey?
        @State var applying = false
        @State var removing = false

        init(plan: NativePlan, scenario: NativePlanScenario?, locale: Locale) {
            self.plan = plan
            self.scenario = scenario
            _name = State(initialValue: scenario?.name ?? "")
            _months = State(initialValue: scenario?.horizonMonths ?? 12)
            _floor = State(initialValue: NativePlanFloorInput(scenario?.floor, locale: locale))
            _dates = State(initialValue: scenario?.stageDates ?? [:])
            _option = State(initialValue: scenario?.option)
            _receipts = State(initialValue: scenario?.receipts ?? [])
        }

        var reporting: Currency? { plan.currency ?? currencySession?.value?.reportingCurrency }

        var draft: NativePlanScenario? {
            guard let reporting, let money = floor.value(reporting: reporting, locale: locale) else { return nil }
            return .init(
                id: scenario?.id ?? .init(), name: name.isEmpty ? plan.name : name, horizonMonths: months, floor: money,
                stageDates: dates, option: option, receipts: receipts)
        }

        var result: NativePlanScenarioResult? {
            guard let draft, let reporting, let read = ledger.financialRead,
                let today = ledger.financialDay(referenceDate)
            else { return nil }
            return NativePlanScenarioRun.result(
                draft, plan: plan, plans: life?.book?.plans ?? [plan], read: read,
                market: .init(
                    cutoff: today, rates: currencySession?.value?.activeRates ?? [], reporting: reporting))
        }

        private func draftValues() -> [AnyHashable] {
            [
                name, months, floor, dates, option as AnyHashable, receipts, receiptName, receiptAmount,
                receiptDay as AnyHashable,
            ]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: "Check if it fits", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && life?.isSaving == false, save: save
            ) {
                Section {
                    TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.plan.scenario.name")
                    Stepper(value: $months, in: 1...24) { Text.shell("Over \(months) months") }
                        .accessibilityIdentifier("native.plan.scenario.months")
                    HStack {
                        NativeLifeAmountField(
                            title: "Keep at least", text: $floor.text,
                            identifier: "native.plan.scenario.floor",
                            keyboard: .numbersAndPunctuation)
                        if let reporting { Text(verbatim: floor.currency(reporting: reporting).code) }
                    }
                }
                stageSection
                optionSection
                receiptSection
                if let result {
                    NativePlanScenarioResultSection(
                        result: result, locale: locale, today: ledger.financialDay(referenceDate))
                }
                if scenario != nil {
                    NativePlanScenarioActions(
                        applying: $applying, removing: $removing, apply: { await apply() },
                        remove: { await remove() })
                }
            }
        }

        @ViewBuilder var stageSection: some View {
            if !plan.stages.isEmpty {
                Section {
                    ForEach(plan.stages) { stage in
                        DatePicker(selection: date(for: stage), displayedComponents: .date) {
                            Text(verbatim: NativeNameMask.name(stage.name, hidden: hidden))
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

        func date(for stage: NativePlanStage) -> Binding<Date> {
            Binding(
                get: {
                    (dates[stage.id] ?? stage.dueDate).flatMap(NativeFinancialDay.display)
                        ?? referenceDate ?? ledger.now()
                },
                set: { dates[stage.id] = NativeFinancialDay.from($0) })
        }

        @ViewBuilder var optionSection: some View {
            if !plan.options.isEmpty {
                Section {
                    LumenPicker(selection: $option) {
                        Text.shell("As planned").tag(EntityID<PlanVariant>?.none)
                        ForEach(plan.options) {
                            Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                        }
                    } label: {
                        Text.shell("Option")
                    }
                }
            }
        }

        var receiptSection: some View {
            Section {
                ForEach(receipts) { receipt in
                    LabeledContent {
                        NativePlanAmount(value: receipt.amount)
                    } label: {
                        Text(verbatim: NativeNameMask.name(receipt.name, hidden: hidden))
                        if let day = receipt.date { Text(verbatim: NativePlanText.day(day, locale: locale)) }
                    }
                }
                .onDelete { receipts.remove(atOffsets: $0) }
                TextField(text: $receiptName) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.plan.scenario.receipt.name")
                NativeLifeAmountField(
                    title: "Amount", text: $receiptAmount, identifier: "native.plan.scenario.receipt.amount")
                DatePicker(selection: receiptDate, displayedComponents: .date) { Text.shell("Date") }
                Button {
                    addReceipt()
                } label: {
                    Text.shell("Add expected money")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.scenario.receipt.add").nativeWriteControl()
            } header: {
                Text.shell("Expected money")
            }
        }

        var receiptDate: Binding<Date> {
            Binding(get: { receiptDay ?? referenceDate ?? ledger.now() }, set: { receiptDay = $0 })
        }

        func addReceipt() {
            guard let reporting, let trimmed = NativeLifeFormat.name(receiptName),
                let money = LocalizedMoneyInput.money(receiptAmount, currency: reporting, locale: locale),
                money.amount > .zero
            else {
                message = "Enter a valid amount."
                return
            }
            message = nil
            let day = NativeFinancialDay.from(receiptDate.wrappedValue)
            receipts.append(.init(name: trimmed, amount: money, date: day))
            receiptName = ""
            receiptAmount = ""
        }

        func save() async -> Bool {
            guard let life else { return false }
            guard NativeLifeFormat.name(name) != nil else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            guard let draft else {
                message = "Enter a valid amount."
                return false
            }
            message = nil
            return await life.updatePlan(plan.id, at: ledger.now()) { plan in
                if let index = plan.scenarios.firstIndex(where: { $0.id == draft.id }) {
                    plan.scenarios[index] = draft
                } else {
                    plan.scenarios.append(draft)
                }
            }
        }

        func apply() async {
            guard let life, let draft else { return }
            let applied = await life.updatePlan(plan.id, at: ledger.now()) { plan in
                plan = try NativePlanScenarioRun.apply(draft, to: plan, at: ledger.now())
            }
            if applied { dismiss() } else { message = "Could not save" }
        }

        func remove() async {
            guard let life, let id = scenario?.id else { return }
            let removed = await life.updatePlan(plan.id, at: ledger.now()) { $0.scenarios.removeAll { $0.id == id } }
            if removed { dismiss() } else { message = "Could not save" }
        }
    }
#endif
