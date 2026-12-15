#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanForm: View {
        let route: NativePlanFormRoute
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.dismiss) var dismiss
        @Environment(\.locale) var locale
        @State var name: String
        @State var kind: PlanKind
        @State var target: FinancialDate?
        @State var amount: String
        @State var currency: Currency?
        @State var category: EntityID<VeyrandiCore.Category>?
        @State var note: String
        @State var quantity: Int
        @State var priceUnknown: Bool
        @State var fees: String
        @State var feesIncluded: Bool
        @State var confidence: NativePlanConfidence?
        @State var priority: NativePlanPriority
        @State var template: UUID?
        @State var error: LocalizedStringKey?
        @AccessibilityFocusState var errorFocused: Bool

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

        var editable: NativePlan? { route.copy ?? route.original }

        var purchaseForm: Bool {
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

        var form: some View {
            LumenForm {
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
                        Text.shell(error).foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                        if error == Self.couldNotSave { Text.shell("Your entry is kept. Nothing was changed.") }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($errorFocused)
                    .accessibilityIdentifier("native.plans.form.failed")
                }
            }
        }

        @ToolbarContentBuilder var toolbar: some ToolbarContent {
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

        var templates: [NativePlanTemplate] {
            (life?.book?.planTemplates ?? []).filter { ($0.kind == .purchase) == (kind == .purchase) }
        }

        var templateSection: some View {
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

        @ViewBuilder var planSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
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

        @ViewBuilder var purchaseSection: some View {
            Section {
                Stepper(value: $quantity, in: 1...99) {
                    LabeledContent {
                        Text(verbatim: quantity.formatted(.number.locale(locale))).foregroundStyle(Lumen.secondaryInk)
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

        @ViewBuilder var estimateSection: some View {
            Section {
                NativeLifeAmountField(title: "Estimate", text: $amount, identifier: "native.plans.form.estimate")
                currencyPicker
            } footer: {
                Text.shell("A plan moves no money. Leave the estimate empty when the price is not known.")
            }
        }

        var currencyPicker: some View {
            let selection = Binding(
                get: { currency },
                set: { next in
                    amount = LocalizedMoneyInput.retained(amount, from: currency, to: next)
                    fees = LocalizedMoneyInput.retained(fees, from: currency, to: next)
                    currency = next
                })
            return Picker(selection: selection) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
        }

        @ViewBuilder var detailsSection: some View {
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
                TextField(text: $note, axis: .vertical) { Text.shell("Note").foregroundStyle(Lumen.secondaryInk) }
            }
        }

    }

#endif
