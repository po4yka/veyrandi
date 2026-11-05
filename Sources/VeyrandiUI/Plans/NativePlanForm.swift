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
    }

    /// Creates or edits a plan. A plan moves no money; the save replaces the life book with its revision, and a
    /// failed save keeps the input.
    struct NativePlanForm: View {
        let route: NativePlanFormRoute
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name: String
        @State private var kind: PlanKind
        @State private var status: NativePlanStatus
        @State private var target: FinancialDate?
        @State private var amount: String
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var note: String
        @State private var error: LocalizedStringKey?
        @AccessibilityFocusState private var errorFocused: Bool

        init(route: NativePlanFormRoute, locale: Locale) {
            self.route = route
            let plan = route.original
            _name = State(initialValue: plan?.name ?? "")
            _kind = State(initialValue: plan?.kind ?? (route.purchase ? .purchase : .event))
            _status = State(initialValue: plan?.status ?? .active)
            _target = State(initialValue: plan?.targetDate)
            _amount = State(initialValue: plan?.estimate.map { NativePlanText.input($0, locale: locale) } ?? "")
            _currency = State(initialValue: plan?.estimate?.currency)
            _category = State(initialValue: plan?.category)
            _note = State(initialValue: plan?.note ?? "")
        }

        var body: some View {
            NavigationStack {
                Form {
                    planSection
                    if route.original?.costs.isEmpty != false { estimateSection }
                    if let error {
                        Section {
                            Text.shell(error).foregroundStyle(.red)
                            if error == Self.couldNotSave { Text.shell("Your entry is kept. Nothing was changed.") }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityFocused($errorFocused)
                        .accessibilityIdentifier("native.plans.form.failed")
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
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(trimmedName.isEmpty || life?.isSaving != false)
                        .accessibilityIdentifier("native.plans.form.save")
                    }
                }
                .onAppear { currency = currency ?? currencies.first }
                .onChange(of: error) { _, new in errorFocused = new != nil }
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
                Picker(selection: $status) {
                    ForEach(NativePlanText.statuses, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.status($0))).tag($0)
                    }
                } label: {
                    Text.shell("Plan status")
                }
                Toggle(isOn: dated) { Text.shell("Target date") }
                if target != nil {
                    DatePicker(selection: targetDay, displayedComponents: .date) { Text.shell("Date") }
                }
            }
        }

        @ViewBuilder private var estimateSection: some View {
            Section {
                NativeLifeAmountField(title: "Estimate", text: $amount, identifier: "native.plans.form.estimate")
                Picker(selection: $currency) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                TextField(text: $note, axis: .vertical) { Text.shell("Note") }
            } footer: {
                Text.shell("A plan moves no money. Leave the estimate empty when the price is not known.")
            }
        }

        private var title: LocalizedStringKey {
            if route.original != nil { return "Edit plan" }
            return route.purchase ? "New purchase" : "New expense or event"
        }

        private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            let units = (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
            return ([route.original?.estimate?.currency].compactMap { $0 } + units)
                .filter { seen.insert($0.code).inserted }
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

        /// Nil text is no estimate; text that does not parse fails the save.
        private func estimate() throws -> Money? {
            let text = amount.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            guard let currency else { throw DomainValidationError.invalidValue("plan estimate") }
            return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }

        private static let couldNotSave: LocalizedStringKey = "Could not save"

        /// Input errors name the field; a failed save keeps the input and says that nothing changed.
        private func save() async {
            guard let life else { return }
            guard let trimmedName = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            // An empty estimate is nil and is saved as an unknown price; only text that does not parse fails.
            let parsed: Money?
            do {
                parsed = try estimate()
            } catch {
                self.error = "Enter a valid amount."
                return
            }
            error = nil
            let now = Date()
            let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            let saved = await life.update { book in
                if let original = route.original {
                    guard let index = book.plans.firstIndex(where: { $0.id == original.id }) else {
                        throw DomainValidationError.missingReference("plan")
                    }
                    var plan = book.plans[index]
                    plan.name = trimmedName
                    plan.kind = kind
                    plan.status = status
                    plan.targetDate = target
                    plan.estimate = parsed
                    plan.category = category
                    plan.note = note.isEmpty ? nil : note
                    plan.updatedAt = max(now, plan.createdAt)
                    book.plans[index] = plan
                } else {
                    book.plans.append(
                        NativePlan(
                            name: trimmedName, kind: kind, status: status, targetDate: target, estimate: parsed,
                            category: category, note: note.isEmpty ? nil : note,
                            wishlist: kind == .purchase ? .wanted : nil, createdAt: now, updatedAt: now))
                }
            }
            if saved { dismiss() } else { error = Self.couldNotSave }
        }
    }
#endif
