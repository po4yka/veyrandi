#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Which plan the form creates or edits.
    struct NativePlanFormRoute: Identifiable {
        let id = UUID()
        /// The plan to edit; nil creates one.
        let original: NativePlan?
        /// For a new plan: a purchase, or an expense or event.
        let purchase: Bool
        /// A prepared copy of another plan. The form saves it as a new plan.
        var copy: NativePlan?
        /// Called after a save, so the page can offer Undo.
        var saved: ((NativePlanUndo) -> Void)?
    }

    /// The plan before a save: Undo puts it back, or removes a plan that the save created.
    struct NativePlanUndo: Identifiable {
        let id = UUID()
        let planID: UUID
        let before: NativePlan?
    }

    /// The notice after a plan save, with Undo. Undo goes through the same life book save.
    struct NativePlanUndoRow: View {
        @Binding var undo: NativePlanUndo?
        @Environment(\.nativeLifeSession) private var life

        var body: some View {
            if let value = undo {
                Section {
                    HStack {
                        Text.shell("Plan saved")
                        Spacer()
                        Button {
                            Task { await restore(value) }
                        } label: {
                            Text.shell("Undo")
                        }
                        .disabled(life?.isSaving != false)
                        .accessibilityIdentifier("native.plan.undo")
                    }
                }
            }
        }

        private func restore(_ value: NativePlanUndo) async {
            guard let life else { return }
            let restored = await life.update { book in
                if let before = value.before, let index = book.plans.firstIndex(where: { $0.id == value.planID }) {
                    var plan = before
                    plan.updatedAt = max(Date(), book.plans[index].updatedAt)
                    book.plans[index] = plan
                } else {
                    book.plans.removeAll { $0.id == value.planID }
                }
            }
            if restored { undo = nil }
        }
    }

    /// Creates or edits a plan. A plan moves no money; the save replaces the life book with its revision, and a
    /// failed save keeps the input. A purchase reads quantity, price each and fees, and shows the live total.
    struct NativePlanForm: View {
        let route: NativePlanFormRoute
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name: String
        @State private var kind: PlanKind
        @State private var target: FinancialDate?
        @State private var amount: String
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var note: String
        @State private var quantity: Int
        @State private var priceUnknown: Bool
        @State private var fees: String
        @State private var feesIncluded: Bool
        @State private var confidence: NativePlanConfidence?
        @State private var priority: NativePlanPriority
        @State private var template: UUID?
        @State private var error: LocalizedStringKey?
        @AccessibilityFocusState private var errorFocused: Bool

        init(route: NativePlanFormRoute, locale: Locale) {
            self.route = route
            let plan = route.copy ?? route.original
            let fields = plan.flatMap { NativePlanPurchase(reading: $0) }
            func text(_ value: Money?) -> String { value.map { NativePlanText.input($0, locale: locale) } ?? "" }
            _name = State(initialValue: plan?.name ?? "")
            _kind = State(initialValue: plan?.kind ?? (route.purchase ? .purchase : .event))
            _target = State(initialValue: plan?.targetDate)
            _amount = State(initialValue: text(fields.map { $0.price } ?? plan?.estimate))
            _currency = State(
                initialValue: fields?.price?.currency ?? fields?.fees?.currency ?? plan?.estimate?.currency)
            _category = State(initialValue: plan?.category)
            _note = State(initialValue: plan?.note ?? "")
            _quantity = State(initialValue: fields?.quantity ?? 1)
            _priceUnknown = State(
                initialValue: plan != nil && (fields.map { $0.price == nil } ?? (plan?.estimate == nil)))
            _fees = State(initialValue: text(fields?.fees))
            _feesIncluded = State(initialValue: fields?.feesIncluded ?? false)
            _confidence = State(initialValue: plan?.quote.confidence)
            _priority = State(initialValue: plan?.priority ?? .normal)
        }

        private var editable: NativePlan? { route.copy ?? route.original }

        /// A purchase reads costs only when it has none or the form can read them back.
        private var purchaseForm: Bool {
            kind == .purchase && (editable.map { $0.costs.isEmpty || NativePlanPurchase(reading: $0) != nil } ?? true)
        }

        var body: some View {
            NavigationStack {
                form
                    .navigationTitle(Text.shell(title))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar { toolbar }
                    .onAppear { currency = currency ?? currencies.first }
                    .onChange(of: error) { _, new in errorFocused = new != nil }
                    .onChange(of: template) { _, id in apply(templates.first { $0.id == id }) }
            }
            .interactiveDismissDisabled()
        }

        private var form: some View {
            Form {
                if route.original == nil, route.copy == nil, !templates.isEmpty { templateSection }
                planSection
                if purchaseForm {
                    purchaseSection
                } else if editable?.costs.isEmpty != false {
                    estimateSection
                }
                detailsSection
                if let error {
                    Section {
                        Text.shell(error).foregroundStyle(Color("OverviewNegative", bundle: .module))
                        if error == Self.couldNotSave { Text.shell("Your entry is kept. Nothing was changed.") }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($errorFocused)
                    .accessibilityIdentifier("native.plans.form.failed")
                }
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task { await save() }
                } label: {
                    Text.shell("Save")
                }
                .disabled(trimmedName.isEmpty || life?.isSaving != false)
                .accessibilityIdentifier("native.plans.form.save")
            }
        }
    }

    extension NativePlanForm {

        private var templates: [NativePlanTemplate] {
            (life?.book?.planTemplates ?? []).filter { ($0.kind == .purchase) == (kind == .purchase) }
        }

        private var templateSection: some View {
            Section {
                Picker(selection: $template) {
                    Text.shell("None").tag(UUID?.none)
                    ForEach(templates) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                } label: {
                    Text.shell("Start from a template")
                }
                .accessibilityIdentifier("native.plans.form.template")
            }
        }

        @ViewBuilder private var planSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name") }
                    .accessibilityIdentifier("native.plans.form.name")
                if kind != .purchase {
                    Picker(selection: $kind) {
                        ForEach(NativePlanText.expenseKinds, id: \.self) {
                            Text.shell(LocalizedStringKey(NativePlanText.kind($0))).tag($0)
                        }
                    } label: {
                        Text.shell("Plan type")
                    }
                }
                Toggle(isOn: dated) { Text.shell("Target date") }
                if target != nil {
                    DatePicker(selection: targetDay, displayedComponents: .date) { Text.shell("Date") }
                }
            } footer: {
                if route.copy != nil { Text.shell("Links, funding and payments are not copied.") }
            }
        }

        @ViewBuilder private var purchaseSection: some View {
            Section {
                Stepper(value: $quantity, in: 1...99) {
                    LabeledContent {
                        Text(verbatim: quantity.formatted(.number.locale(locale)))
                    } label: {
                        Text.shell("Quantity")
                    }
                }
                .accessibilityIdentifier("native.plans.form.quantity")
                Toggle(isOn: $priceUnknown) { Text.shell("Price not known yet") }
                    .accessibilityIdentifier("native.plans.form.unknown")
                if !priceUnknown {
                    NativeLifeAmountField(title: "Price each", text: $amount, identifier: "native.plans.form.price")
                }
                currencyPicker
                NativeLifeAmountField(title: "Delivery or fees", text: $fees, identifier: "native.plans.form.fees")
                Toggle(isOn: $feesIncluded) { Text.shell("Included in the price") }
                    .accessibilityIdentifier("native.plans.form.included")
                LabeledContent {
                    if let total = liveTotal {
                        NativePlanAmount(value: total)
                    } else {
                        Text.shell("Price not set")
                    }
                } label: {
                    Text.shell("Total")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.plans.form.total")
            }
        }

        @ViewBuilder private var estimateSection: some View {
            Section {
                NativeLifeAmountField(title: "Estimate", text: $amount, identifier: "native.plans.form.estimate")
                currencyPicker
            } footer: {
                Text.shell("A plan moves no money. Leave the estimate empty when the price is not known.")
            }
        }

        private var currencyPicker: some View {
            Picker(selection: $currency) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
        }

        @ViewBuilder private var detailsSection: some View {
            Section {
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                if purchaseForm {
                    Picker(selection: $confidence) {
                        Text.shell("None").tag(NativePlanConfidence?.none)
                        ForEach(NativePlanConfidence.allCases, id: \.self) {
                            Text.shell(LocalizedStringKey(NativePlanText.confidence($0))).tag(Optional($0))
                        }
                    } label: {
                        Text.shell("Confidence")
                    }
                }
                Picker(selection: $priority) {
                    ForEach(NativePlanPriority.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.priority($0))).tag($0)
                    }
                } label: {
                    Text.shell("Priority")
                }
                .accessibilityIdentifier("native.plans.form.priority")
                TextField(text: $note, axis: .vertical) { Text.shell("Note") }
            }
        }

    }

    extension NativePlanForm {
        private var title: LocalizedStringKey {
            if route.original != nil { return "Edit plan" }
            if route.copy != nil, kind != .purchase { return "New plan" }
            return kind == .purchase ? "New purchase" : "New expense or event"
        }

        private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            let units = (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
            return ([currency, editable?.estimate?.currency].compactMap { $0 } + units)
                .filter { seen.insert($0.code).inserted }
        }

        private var liveTotal: Money? {
            guard !priceUnknown, let price = try? money(amount) else { return nil }
            let extra = (try? money(fees)) ?? nil
            return try? NativePlanPurchase(quantity: quantity, price: price, fees: extra, feesIncluded: feesIncluded)
                .total()
        }

        private var dated: Binding<Bool> {
            Binding(
                get: { target != nil },
                set: { target = $0 ? NativeFinancialDay.current(referenceDate) : nil })
        }

        private var targetDay: Binding<Date> {
            Binding(
                get: { target.flatMap(NativeFinancialDay.display) ?? Date() },
                set: { target = NativeFinancialDay.from($0) })
        }

        /// Fills the empty form from a template. The template keeps its name, costs, priority and note.
        private func apply(_ template: NativePlanTemplate?) {
            guard let template else { return }
            name = template.name
            category = template.category
            priority = template.priority
            note = template.note ?? ""
            let plan = NativePlan(
                name: template.name, kind: template.kind, estimate: template.estimate, costs: template.costs,
                createdAt: .distantPast, updatedAt: .distantPast)
            if let fields = NativePlanPurchase(reading: plan) {
                quantity = fields.quantity
                priceUnknown = fields.price == nil
                amount = fields.price.map { NativePlanText.input($0, locale: locale) } ?? ""
                fees = fields.fees.map { NativePlanText.input($0, locale: locale) } ?? ""
                feesIncluded = fields.feesIncluded
                currency = fields.price?.currency ?? currency
            } else if let estimate = template.estimate {
                amount = NativePlanText.input(estimate, locale: locale)
                currency = estimate.currency
                priceUnknown = false
            }
        }

        /// Nil text is no amount; text that does not parse fails the save.
        private func money(_ text: String) throws -> Money? {
            let text = text.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            guard let currency else { throw DomainValidationError.invalidValue("plan estimate") }
            return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }

        private static let couldNotSave: LocalizedStringKey = "Could not save"

        /// The plan with the typed fields on top of its earlier state, or of the copy or a new plan.
        private func edited(_ base: NativePlan, name: String, at now: Date) throws -> NativePlan {
            var plan = base
            plan.name = name
            plan.kind = kind
            plan.targetDate = target
            plan.category = category
            plan.priority = priority
            let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            plan.note = note.isEmpty ? nil : note
            if purchaseForm {
                let price = priceUnknown ? nil : try money(amount)
                let extra = try money(fees)
                plan.costs = try NativePlanPurchase(
                    quantity: quantity, price: price, fees: extra, feesIncluded: feesIncluded
                ).costs(
                    name: name, feeName: Localizer(locale: locale)("Delivery or fees"), keeping: base.costs)
                plan.estimate = nil
                plan.quote.confidence = confidence
            } else if base.costs.isEmpty {
                plan.estimate = try money(amount)
            }
            plan.updatedAt = max(now, plan.createdAt)
            return plan
        }

        /// Input errors name the field; a failed save keeps the input and says that nothing changed.
        private func save() async {
            guard let life else { return }
            guard let trimmedName = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let now = Date()
            let base =
                editable
                ?? NativePlan(
                    name: trimmedName, kind: kind, status: .active,
                    wishlist: kind == .purchase ? .wanted : nil, createdAt: now, updatedAt: now)
            let plan: NativePlan
            do {
                plan = try edited(base, name: trimmedName, at: now)
            } catch {
                self.error = "Enter a valid amount."
                return
            }
            error = nil
            var before: NativePlan?
            let saved = await life.update { book in
                if let original = route.original {
                    guard let index = book.plans.firstIndex(where: { $0.id == original.id }) else {
                        throw DomainValidationError.missingReference("plan")
                    }
                    before = book.plans[index]
                    // The current stored plan keeps links and payments that changed while the form was open.
                    book.plans[index] = try edited(book.plans[index], name: trimmedName, at: now)
                } else {
                    book.plans.append(plan)
                }
            }
            if saved {
                route.saved?(.init(planID: route.original?.id ?? plan.id, before: before))
                dismiss()
            } else {
                error = Self.couldNotSave
            }
        }
    }
#endif
