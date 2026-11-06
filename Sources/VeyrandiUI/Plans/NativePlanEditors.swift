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
            case .funding: NativePlanFundingSheet(plan: plan, figures: figures, locale: locale)
            case .record(let stage, let role):
                NativePlanRecordSheet(plan: plan, stage: stage, role: role, locale: locale)
            case .status(let status): NativePlanStatusSheet(plan: plan, status: status, figures: figures)
            case .comparison: NativePlanComparisonSheet(plan: plan)
            case .scenario(let scenario): NativePlanScenarioSheet(plan: plan, scenario: scenario, locale: locale)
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
                Form {
                    content
                    if let message {
                        Text.shell(message).foregroundStyle(.red).accessibilityIdentifier("native.plan.editor.message")
                    }
                    // A message says what to fix, so the general failure stays hidden while one shows.
                    if failed && message == nil {
                        Section {
                            Text.shell("Could not save").foregroundStyle(.red)
                            Text.shell("Your entry is kept. Nothing was changed.")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.plan.editor.failed")
                    }
                }
                .navigationTitle(Text.shell(title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task {
                                saving = true
                                defer { saving = false }
                                failed = false
                                if await save() {
                                    dismiss()
                                } else {
                                    failed = true
                                }
                            }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(!canSave || saving)
                        .accessibilityIdentifier("native.plan.editor.save")
                    }
                }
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
            if removed { dismiss() }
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

    /// Adds or edits a payment stage or a deposit. A stage with payments cannot be removed.
    struct NativePlanStageForm: View {
        let plan: NativePlan
        let stage: NativePlanStage?
        let deposit: Bool
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name: String
        @State private var kind: NativePlanStageKind
        @State private var amount: String
        @State private var currency: Currency?
        @State private var due: FinancialDate?
        @State private var refundable: Bool
        @State private var booked: Bool
        @State private var note: String
        @State private var message: LocalizedStringKey?
        @State private var removing = false

        init(plan: NativePlan, stage: NativePlanStage?, deposit: Bool, locale: Locale) {
            self.plan = plan
            self.stage = stage
            self.deposit = deposit
            _name = State(initialValue: stage?.name ?? "")
            _kind = State(initialValue: stage?.kind ?? (deposit ? .deposit : .payment))
            _amount = State(initialValue: stage.map { NativePlanText.input($0.amount, locale: locale) } ?? "")
            _currency = State(initialValue: stage?.amount.currency ?? plan.stages.first?.amount.currency ?? plan.currency)
            _due = State(initialValue: stage?.dueDate)
            _refundable = State(initialValue: stage?.refundable ?? deposit)
            _booked = State(initialValue: stage?.bookingNote != nil)
            _note = State(initialValue: stage?.bookingNote ?? "")
        }

        private var hasPayments: Bool { plan.payments.contains { $0.stage == stage?.id && stage != nil } }

        private var dated: Binding<Bool> {
            Binding(
                get: { due != nil },
                set: { due = $0 ? NativeFinancialDay.current(referenceDate) : nil })
        }

        private var dueDay: Binding<Date> {
            Binding(
                get: { due.flatMap(NativeFinancialDay.display) ?? Date() },
                set: { due = NativeFinancialDay.from($0) })
        }

        var body: some View {
            NativePlanEditor(
                title: stage == nil ? (deposit ? "Add a deposit" : "Add a payment stage") : "Edit stage",
                message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && !amount.isEmpty
                    && life?.isSaving == false,
                save: save
            ) {
                Section {
                    TextField(text: $name) { Text.shell("Name") }
                        .accessibilityIdentifier("native.plan.stage.name")
                    Picker(selection: $kind) {
                        ForEach(NativePlanStageKind.allCases, id: \.self) {
                            Text.shell(LocalizedStringKey(NativePlanText.stageKind($0))).tag($0)
                        }
                    } label: {
                        Text.shell("Stage type")
                    }
                    TextField(text: $amount) { Text.shell("Amount") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.plan.stage.amount")
                    if plan.stages.isEmpty || plan.stages == [stage].compactMap({ $0 }) {
                        NativePlanCurrencyPicker(selection: $currency, extra: currency)
                    }
                    Toggle(isOn: dated) { Text.shell("Due date") }
                        .disabled(hasPayments)
                        .accessibilityIdentifier("native.plan.stage.dated")
                    if due != nil {
                        DatePicker(selection: dueDay, displayedComponents: .date) { Text.shell("Date") }
                            .disabled(hasPayments)
                    }
                }
                Section {
                    Toggle(isOn: $refundable) { Text.shell("Refundable") }
                        .accessibilityIdentifier("native.plan.stage.refundable")
                    Toggle(isOn: $booked) { Text.shell("Booked") }
                        .accessibilityIdentifier("native.plan.stage.booked")
                    if booked {
                        TextField(text: $note) { Text.shell("Booking note") }
                            .accessibilityIdentifier("native.plan.stage.note")
                    }
                } footer: {
                    Text.shell("A refundable deposit counts as cash out, not as spending. Booked does not mean paid.")
                }
                if stage != nil, !hasPayments {
                    Section {
                        Button(role: .destructive) {
                            removing = true
                        } label: {
                            Text.shell("Remove stage")
                        }
                        .accessibilityIdentifier("native.plan.stage.remove")
                    }
                    .confirmationDialog(Text.shell("Remove stage"), isPresented: $removing) {
                        Button(role: .destructive) {
                            Task { await remove() }
                        } label: {
                            Text.shell("Remove stage")
                        }
                    }
                }
            }
        }

        private func save() async -> Bool {
            guard let life else { return false }
            guard let trimmed = NativeLifeFormat.name(name) else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !booked || !trimmedNote.isEmpty else {
                message = "Enter a booking note."
                return false
            }
            guard let currency, let money = try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale),
                money.amount > .zero
            else {
                message = "Enter a valid amount."
                return false
            }
            message = nil
            let next = NativePlanStage(
                id: stage?.id ?? .init(), name: trimmed, kind: kind, amount: money, dueDate: due,
                refundable: refundable, bookingNote: booked ? trimmedNote : nil)
            return await life.updatePlan(plan.id) { plan in
                if let index = plan.stages.firstIndex(where: { $0.id == next.id }) {
                    plan.stages[index] = next
                } else {
                    plan.stages.append(next)
                }
            }
        }

        private func remove() async {
            guard let life, let id = stage?.id else { return }
            let removed = await life.updatePlan(plan.id) { plan in
                plan.stages.removeAll { $0.id == id }
                plan.waivedStages.remove(id)
                for index in plan.scenarios.indices { plan.scenarios[index].stageDates[id] = nil }
            }
            if removed { dismiss() }
        }
    }

    /// Names one option and lists its costs. The plan page compares options and selects one after a review.
    struct NativePlanOptionForm: View {
        let plan: NativePlan
        let option: NativePlanOption?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name: String
        @State private var message: LocalizedStringKey?
        @State private var addingCost: NativePlanCost??
        @State private var removing = false

        init(plan: NativePlan, option: NativePlanOption?) {
            self.plan = plan
            self.option = option
            _name = State(initialValue: option?.name ?? "")
        }

        private var current: NativePlanOption? {
            life?.book?.plans.first { $0.id == plan.id }?.options.first { $0.id == option?.id }
        }

        var body: some View {
            NativePlanEditor(
                title: option == nil ? "Add an option" : "Edit option", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && life?.isSaving == false, save: save
            ) {
                Section {
                    TextField(text: $name) { Text.shell("Name") }
                        .accessibilityIdentifier("native.plan.option.name")
                }
                if let current {
                    Section {
                        ForEach(current.costs) { cost in
                            Button {
                                addingCost = .some(cost)
                            } label: {
                                LabeledContent {
                                    if let price = cost.price {
                                        NativePlanAmount(value: price)
                                    } else {
                                        Text.shell("Price not set")
                                    }
                                } label: {
                                    Text(verbatim: cost.name)
                                    Text.shell(LocalizedStringKey(NativePlanText.frequency(cost.frequency)))
                                }
                            }
                            .foregroundStyle(.primary)
                            .accessibilityIdentifier("native.plan.option.cost.\(cost.name)")
                        }
                        Button {
                            addingCost = .some(nil)
                        } label: {
                            Text.shell("Add a cost")
                        }
                        .accessibilityIdentifier("native.plan.option.cost.add")
                    } header: {
                        Text.shell("Costs")
                    }
                    Section {
                        Button(role: .destructive) {
                            removing = true
                        } label: {
                            Text.shell("Remove option")
                        }
                        .accessibilityIdentifier("native.plan.option.remove")
                    }
                    .confirmationDialog(Text.shell("Remove option"), isPresented: $removing) {
                        Button(role: .destructive) {
                            Task { await remove() }
                        } label: {
                            Text.shell("Remove option")
                        }
                    }
                }
            }
            .sheet(
                isPresented: Binding(get: { addingCost != nil }, set: { if !$0 { addingCost = nil } })
            ) {
                NativePlanCostForm(
                    plan: plan, cost: addingCost.flatMap { $0 }, option: option?.id, locale: locale)
            }
        }

        private func save() async -> Bool {
            guard let life else { return false }
            guard let trimmed = NativeLifeFormat.name(name) else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            message = nil
            let id = option?.id
            return await life.updatePlan(plan.id) { plan in
                if let id, let index = plan.options.firstIndex(where: { $0.id == id }) {
                    plan.options[index].name = trimmed
                } else {
                    plan.options.append(.init(name: trimmed))
                }
            }
        }

        private func remove() async {
            guard let life, let id = option?.id else { return }
            let removed = await life.updatePlan(plan.id) { plan in
                plan.options.removeAll { $0.id == id }
                if plan.selectedOption == id { plan.selectedOption = nil }
                for index in plan.scenarios.indices where plan.scenarios[index].option == id {
                    plan.scenarios[index].option = nil
                }
            }
            if removed { dismiss() }
        }
    }
#endif
