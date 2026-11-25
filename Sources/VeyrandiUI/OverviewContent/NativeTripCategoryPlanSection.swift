#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The trip budget by category: each planned category with its spending through today, and the spending outside
    /// the plan.
    struct NativeTripCategoryPlanSection: View {
        let trip: NativeOverviewTrip
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editing = false

        var body: some View {
            Section {
                if let spending {
                    ForEach(spending.rows) { row in
                        LabeledContent {
                            Text(verbatim: text(spent: row.spent, planned: row.planned)).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: NativePurchaseCatalog.categoryName(row.category, in: ledger.book) ?? "")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.overview.trip.category.\(row.category.rawValue.uuidString)")
                    }
                    if !spending.rows.isEmpty, spending.other?.isZero != true {
                        NativeLifeMoneyRow(
                            title: "Other categories", value: spending.other, missing: "Incomplete",
                            identifier: "native.overview.trip.category.other")
                    }
                }
                Button {
                    editing = true
                } label: {
                    Text.shell(trip.extras.categoryPlan.isEmpty ? "Plan by category" : "Edit plan").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.overview.trip.category.edit").nativeWriteControl()
            } header: {
                Text.shell("Budget by category").foregroundStyle(Lumen.secondaryInk)
            }
            .sheet(isPresented: $editing) { NativeTripCategoryPlanEditor(trip: trip) }
        }

        private var spending: NativeTripCategorySpending? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                return nil
            }
            return try? NativeTripCategorySpending.read(
                trip: trip, read: read, today: today, rates: currency?.value?.activeRates ?? [])
        }

        /// "€25.00 spent of €100.00 planned", or the planned amount alone when the spending is unknown.
        private func text(spent: Money?, planned: Money) -> String {
            guard !hidden else { return String(localized: "Amounts are hidden", locale: locale) }
            let format = Localizer(locale: locale)
            guard let spent else { return format.money(planned) }
            let shownSpent = format.money(spent), shownPlanned = format.money(planned)
            return String(localized: "\(shownSpent) spent of \(shownPlanned) planned", locale: locale)
        }
    }

    /// Edits the planned amount of each category, in the trip budget currency. An empty amount removes the category.
    struct NativeTripCategoryPlanEditor: View {
        let trip: NativeOverviewTrip
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var amounts: [EntityID<VeyrandiCore.Category>: String] = [:]
        @State private var loaded = false
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) { category in
                            LabeledContent {
                                NativeLifeAmountField(
                                    title: "Amount", text: binding(category.id),
                                    identifier: "native.overview.trip.category.input."
                                        + category.id.rawValue.uuidString)
                            } label: {
                                Text(verbatim: category.name)
                            }
                        }
                    } footer: {
                        Text(verbatim: trip.definition.budget.currency.code)
                    }
                    if failed {
                        Text.shell("Enter a valid amount.")
                    }
                }
                .navigationTitle(Text.shell("Budget by category"))
                .navigationBarTitleDisplayMode(.inline)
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
                        .disabled(content?.isSaving != false)
                        .accessibilityIdentifier("native.overview.trip.category.save")
                    }
                }
            }
            .onAppear(perform: load)
        }

        private func binding(_ id: EntityID<VeyrandiCore.Category>) -> Binding<String> {
            Binding(get: { amounts[id] ?? "" }, set: { amounts[id] = $0 })
        }

        private func load() {
            guard !loaded else { return }
            loaded = true
            for row in trip.extras.categoryPlan {
                amounts[row.category] = NativeLifeFormat.input(row.planned, locale: locale)
            }
        }

        private func save() async {
            let currency = trip.definition.budget.currency
            var plan: [NativeTripCategoryBudget] = []
            // The saved order stays first; new categories follow in the catalog order.
            let order =
                trip.extras.categoryPlan.map(\.category)
                + NativePurchaseCatalog.categories(ledger.book).map(\.id).filter { id in
                    !trip.extras.categoryPlan.contains { $0.category == id }
                }
            for id in order {
                guard let text = amounts[id].flatMap(NativeLifeFormat.optionalText) else { continue }
                guard let money = try? LocalizedMoneyInput.parse(text, currency: currency, locale: locale),
                    let row = try? NativeTripCategoryBudget(category: id, planned: money)
                else { failed = true; return }
                plan.append(row)
            }
            let extras = NativeTripExtras(
                travelCurrency: trip.extras.travelCurrency, sharing: trip.extras.sharing, categoryPlan: plan)
            if await NativeTripExtrasWriter(content: content, read: ledger.financialRead).save(trip, extras: extras) {
                dismiss()
            } else {
                failed = true
            }
        }
    }
#endif
