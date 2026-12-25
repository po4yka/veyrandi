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
        @Environment(\.amountsHidden) private var hidden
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
        @State var templatePlan: NativePlan?
        @State var error: LocalizedStringKey?
        @AccessibilityFocusState var errorFocused: Bool

        init(route: NativePlanFormRoute, locale: Locale) {
            self.route = route
            let plan = route.copy ?? route.original
            let entry = NativePlanEntry(plan)
            let fields = entry.purchase
            func text(_ value: Money?) -> String { value.map { NativePlanText.input($0, locale: locale) } ?? "" }
            _name = State(initialValue: plan?.name ?? "")
            _kind = State(initialValue: plan?.kind ?? (route.purchase ? .purchase : .other))
            _target = State(initialValue: plan?.targetDate)
            _amount = State(initialValue: text(entry.amount))
            _currency = State(initialValue: entry.currency)
            _category = State(initialValue: plan?.category)
            _note = State(initialValue: plan?.note ?? "")
            _quantity = State(initialValue: fields?.quantity ?? 1)
            _priceUnknown = State(initialValue: plan != nil && entry.amount == nil)
            _fees = State(initialValue: text(fields?.fees))
            _feesIncluded = State(initialValue: fields?.feesIncluded ?? false)
            _confidence = State(initialValue: plan?.quote.confidence)
            _priority = State(initialValue: plan?.priority ?? .normal)
        }

        var editable: NativePlan? { route.copy ?? route.original ?? templatePlan }

        var purchaseForm: Bool {
            kind == .purchase && (editable.map { $0.costs.isEmpty || NativePlanPurchase(reading: $0) != nil } ?? true)
        }

        var body: some View {
            NavigationStack {
                form
                    .lumenSheetTitle(title)
                    .toolbar { toolbar }
                    .modifier(
                        NativeDraftCancellation(
                            fields: draftValues, busy: life?.isSaving == true, dismiss: dismiss,
                            prepare: { currency = currency ?? currencies.first })
                    )
                    .onChange(of: error) { _, new in errorFocused = new != nil }
                    .onChange(of: template) { _, id in apply(templates.first { $0.id == id }) }
            }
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

        private func draftValues() -> [AnyHashable] {
            [
                name, kind, target as AnyHashable, amount, currency as AnyHashable, category as AnyHashable,
                note, quantity, priceUnknown, fees, feesIncluded, confidence as AnyHashable, priority,
                template as AnyHashable,
            ]
        }

        @ToolbarContentBuilder var toolbar: some ToolbarContent {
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
                LumenPicker(selection: $template) {
                    Text.shell("None").tag(UUID?.none)
                    ForEach(templates) {
                        Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                    }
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
                    LumenPicker(selection: $kind) {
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
                if route.copy != nil { Text.shell("Links, money set aside and payments are not copied.") }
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
            return LumenPicker(selection: selection) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
        }

        @ViewBuilder var detailsSection: some View {
            Section {
                LumenPicker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                if purchaseForm {
                    LumenPicker(selection: $confidence) {
                        Text.shell("None").tag(NativePlanConfidence?.none)
                        ForEach(NativePlanConfidence.allCases, id: \.self) {
                            Text.shell(LocalizedStringKey(NativePlanText.confidence($0))).tag(Optional($0))
                        }
                    } label: {
                        Text.shell("Confidence")
                    }
                }
                LumenPicker(selection: $priority) {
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
