#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Routes one sheet of a plan page to its view.
    struct NativePlanSheetView: View {
        let sheet: NativePlanSheet
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Environment(\.locale) private var locale

        var body: some View {
            switch sheet {
            case .cost(let cost, let option):
                NativePlanCostForm(plan: plan, cost: cost, option: option, locale: locale)
            case .stage(let stage, let deposit):
                NativePlanStageForm(plan: plan, stage: stage, deposit: deposit, locale: locale)
            case .option(let option): NativePlanOptionForm(plan: plan, option: option)
            case .funding: NativePlanFundingSheet(plan: plan, figures: figures, locale: locale).nativeLargeFormSheet()
            case .record(let stage, let role):
                NativePlanRecordSheet(plan: plan, stage: stage, role: role, locale: locale)
            case .status(let status): NativePlanStatusSheet(plan: plan, status: status, figures: figures)
            case .comparison: NativePlanComparisonSheet(plan: plan)
            case .scenario(let scenario): NativePlanScenarioSheet(plan: plan, scenario: scenario, locale: locale)
            case .estimate: NativePlanEstimateSheet(plan: plan, locale: locale)
            }
        }
    }

    /// The frame of a plan editor. A failed save keeps the input and says that nothing changed.
    struct NativePlanEditor<Content: View>: View {
        let title: LocalizedStringKey
        var message: LocalizedStringKey?
        var saved: Bool = true
        var canSave: Bool = true
        let save: () async -> Bool
        @ViewBuilder let content: Content
        @Environment(\.dismiss) private var dismiss
        @State private var failed = false
        @State private var saving = false

        var body: some View {
            NavigationStack {
                form
                    .navigationTitle(Text.shell(title))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar { actions }
            }
        }

        private var form: some View {
            Form {
                content
                if let message {
                    Text.shell(message).foregroundStyle(Color("OverviewNegative", bundle: .module))
                        .accessibilityIdentifier("native.plan.editor.message")
                }
                // A message says what to fix, so the general failure stays hidden while one shows.
                if failed && message == nil {
                    Section {
                        Text.shell("Could not save").foregroundStyle(Color("OverviewNegative", bundle: .module))
                        Text.shell("Your entry is kept. Nothing was changed.")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.editor.failed")
                }
            }
        }

        @ToolbarContentBuilder private var actions: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task { await submit() }
                } label: {
                    Text.shell("Save")
                }
                .disabled(!canSave || saving)
                .accessibilityIdentifier("native.plan.editor.save")
            }
        }

        private func submit() async {
            saving = true
            defer { saving = false }
            failed = false
            if await save() {
                dismiss()
            } else {
                failed = true
            }
        }
    }

    extension NativeLifeSession {
        /// Replaces one plan of the book through one save.
        func updatePlan(_ id: UUID, _ edit: (inout NativePlan) throws -> Void) async -> Bool {
            await update { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                try edit(&book.plans[index])
                book.plans[index].updatedAt = max(Date(), book.plans[index].createdAt)
            }
        }
    }

    /// Adds or edits one cost. An empty price is a known cost with an unknown price.
    struct NativePlanCostForm: View {
        let plan: NativePlan
        let cost: NativePlanCost?
        let option: EntityID<PlanVariant>?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name: String
        @State private var kind: CostKind
        @State private var quantity: Int
        @State private var price: String
        @State private var currency: Currency?
        @State private var frequency: NativePlanCostFrequency
        @State private var included: Bool
        @State private var optional: Bool
        @State private var message: LocalizedStringKey?
        @State private var removing = false

        init(plan: NativePlan, cost: NativePlanCost?, option: EntityID<PlanVariant>?, locale: Locale) {
            self.plan = plan
            self.cost = cost
            self.option = option
            _name = State(initialValue: cost?.name ?? "")
            _kind = State(initialValue: cost?.kind ?? .item)
            _quantity = State(initialValue: cost?.quantity ?? 1)
            _price = State(initialValue: cost?.price.map { NativePlanText.input($0, locale: locale) } ?? "")
            _currency = State(initialValue: cost?.price?.currency ?? plan.currency)
            _frequency = State(initialValue: cost?.frequency ?? .once)
            _included = State(initialValue: cost?.includedInPrice ?? false)
            _optional = State(initialValue: cost.map { !$0.required } ?? false)
        }

        var body: some View {
            NativePlanEditor(
                title: cost == nil ? "Add a cost" : "Edit cost", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && life?.isSaving == false, save: save
            ) {
                nameSection
                priceSection
                removeSection
            }
        }

        @ViewBuilder private var nameSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name") }
                    .accessibilityIdentifier("native.plan.cost.name")
                Picker(selection: $kind) {
                    ForEach(NativePlanText.costKinds, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.costKind($0))).tag($0)
                    }
                } label: {
                    Text.shell("Cost type")
                }
                Stepper(value: $quantity, in: 1...99) {
                    Text.shell("Quantity \(quantity)")
                }
                .accessibilityIdentifier("native.plan.cost.quantity")
            }
        }

        @ViewBuilder private var priceSection: some View {
            Section {
                TextField(text: $price) { Text.shell("Price each") }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.plan.cost.price")
                NativePlanCurrencyPicker(selection: $currency, extra: cost?.price?.currency ?? plan.currency)
                Picker(selection: $frequency) {
                    ForEach(NativePlanCostFrequency.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.frequency($0))).tag($0)
                    }
                } label: {
                    Text.shell("How often")
                }
                .accessibilityIdentifier("native.plan.cost.frequency")
                Toggle(isOn: $included) { Text.shell("Included in the price") }
                    .accessibilityIdentifier("native.plan.cost.included")
                Toggle(isOn: $optional) { Text.shell("Optional") }
                    .accessibilityIdentifier("native.plan.cost.optional")
            } footer: {
                Text.shell("Leave the price empty when it is not known yet.")
            }
        }

        @ViewBuilder private var removeSection: some View {
            if cost != nil {
                Section {
                    Button(role: .destructive) {
                        removing = true
                    } label: {
                        Text.shell("Remove cost")
                    }
                    .accessibilityIdentifier("native.plan.cost.remove")
                }
                .confirmationDialog(Text.shell("Remove cost"), isPresented: $removing) {
                    Button(role: .destructive) {
                        Task { await remove() }
                    } label: {
                        Text.shell("Remove cost")
                    }
                }
            }
        }

        private func parsed() throws -> Money? {
            let text = price.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            guard let currency else { throw DomainValidationError.invalidValue("plan cost") }
            return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }

        private func save() async -> Bool {
            guard let life else { return false }
            guard let trimmed = NativeLifeFormat.name(name) else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            let money: Money?
            do {
                money = try parsed()
            } catch {
                message = "Enter a valid amount."
                return false
            }
            message = nil
            let next = NativePlanCost(
                id: cost?.id ?? .init(), name: trimmed, kind: kind, required: !optional, quantity: quantity,
                price: money, includedInPrice: included, frequency: frequency)
            let option = option
            return await life.updatePlan(plan.id) { plan in
                if let option, let index = plan.options.firstIndex(where: { $0.id == option }) {
                    Self.put(next, in: &plan.options[index].costs)
                } else {
                    Self.put(next, in: &plan.costs)
                }
            }
        }

        private static func put(_ value: NativePlanCost, in costs: inout [NativePlanCost]) {
            if let index = costs.firstIndex(where: { $0.id == value.id }) {
                costs[index] = value
            } else {
                costs.append(value)
            }
        }

        private func remove() async {
            guard let life, let id = cost?.id else { return }
            let removed = await life.updatePlan(plan.id) { plan in
                plan.costs.removeAll { $0.id == id }
                plan.fulfilledCosts.remove(id)
                for index in plan.options.indices { plan.options[index].costs.removeAll { $0.id == id } }
            }
            if removed { dismiss() } else { message = "Could not save" }
        }
    }

    /// The currencies of the active units of the space, with the current one first.
    struct NativePlanCurrencyPicker: View {
        @Binding var selection: Currency?
        let extra: Currency?
        @Environment(NativeLedgerSession.self) private var ledger

        private var currencies: [Currency] {
            var seen: Set<String> = []
            let units = (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
            return ([extra].compactMap { $0 } + units).filter { seen.insert($0.code).inserted }
        }

        var body: some View {
            Picker(selection: $selection) {
                ForEach(currencies, id: \.self) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
            .onAppear { if selection == nil { selection = currencies.first } }
            .accessibilityIdentifier("native.plan.currency")
        }
    }
#endif
