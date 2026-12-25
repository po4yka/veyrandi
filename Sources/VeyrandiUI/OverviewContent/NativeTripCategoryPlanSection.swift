#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTripCategoryPlanSection: View {
        let trip: NativeOverviewTrip
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editing = false
        @Figures private var figures

        var body: some View {
            Section {
                if let spending {
                    let times = ledger.financialDay(referenceDate).flatMap {
                        Self.times(spending.rows, on: min($0, trip.definition.dates.end), figures: figures)
                    }
                    ForEach(spending.rows) { row in
                        LabeledContent {
                            let time = times?[row.category]
                            Text(verbatim: time?.shown ?? text(spent: row.spent, planned: row.planned))
                                .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                                .accessibilityLabel(
                                    Text(verbatim: time?.spoken ?? text(spent: row.spent, planned: row.planned)))
                        } label: {
                            Text(
                                verbatim: NativeNameMask.name(
                                    NativePurchaseCatalog.categoryName(row.category, in: ledger.book) ?? "",
                                    hidden: hidden))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.overview.trip.category.\(row.category.rawValue.uuidString)")
                    }
                    if !spending.rows.isEmpty, spending.other?.isZero != true {
                        NativeLifeMoneyRow(
                            title: "Other categories", value: spending.other, missing: "Incomplete",
                            identifier: "native.overview.trip.category.other",
                            time: figures.spending(
                                spending.otherLife, money: spending.other.map(MoneyCalculations.quantity),
                                estimated: false))
                    }
                }
                Button {
                    editing = true
                } label: {
                    Text.shell(trip.extras.categoryPlan.isEmpty ? "Plan by category" : "Edit plan")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.trip.category.edit").nativeWriteControl()
            } header: {
                Text.shell("Budget by category").foregroundStyle(Lumen.secondaryInk)
            }
            .sheet(isPresented: $editing) { NativeTripCategoryPlanEditor(trip: trip) }
        }

        private var spending: NativeTripCategorySpending? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
                return nil
            }
            return NativeTripCategorySpending.readIfAvailable(
                trip: trip, read: read, today: today, rates: currency?.value?.activeRates ?? [])
        }

        static func times(
            _ rows: [NativeTripCategorySpending.Row], on day: FinancialDate, figures: FigureRenderer
        ) -> [EntityID<VeyrandiCore.Category>: (shown: String, spoken: String)]? {
            guard
                let times = figures.block({ basis in
                    let blocks = rows.compactMap { row -> FigureBlock? in
                        guard row.life.expenseComplete, let spent = row.spent, let left = row.remaining else {
                            return nil
                        }
                        let hours = basis.flow(row.life.parts).expense
                        let limit = basis.hours(row.planned, on: day)
                        return FigureBlock(
                            entries: [
                                FigureEntry(
                                    hours: hours, money: ExactRational(spent.amount), as: .level, estimated: false),
                                FigureEntry(
                                    hours: limit, money: ExactRational(row.planned.amount), as: .cost,
                                    estimated: false),
                            ],
                            states: [
                                FigureState(
                                    time: NativeLifeTime.difference(limit, hours), money: ExactRational(left.amount))
                            ])
                    }
                    guard blocks.count == rows.count else { return nil }
                    return FigureBlock(entries: blocks.flatMap(\.entries), states: blocks.flatMap(\.states))
                })
            else { return nil }
            let format = Localizer(locale: figures.locale)
            return Dictionary(
                uniqueKeysWithValues: rows.enumerated().map { index, row in
                    let (spent, limit) = (times[index * 2].text, times[index * 2 + 1].text)
                    return (
                        row.category,
                        (
                            format("\(spent.shown) spent of \(limit.shown) planned"),
                            format("\(spent.spoken) spent of \(limit.spoken) planned")
                        )
                    )
                })
        }

        private func text(spent: Money?, planned: Money) -> String {
            let format = Localizer(locale: locale)
            guard !hidden else { return format("Amounts are hidden") }
            guard let spent else { return format.money(planned) }
            let shownSpent = format.money(spent), shownPlanned = format.money(planned)
            return format("\(shownSpent) spent of \(shownPlanned) planned")
        }
    }

    struct NativeTripCategoryPlanEditor: View {
        let trip: NativeOverviewTrip
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var amounts: [EntityID<VeyrandiCore.Category>: String] = [:]
        @State private var loaded = false
        @State private var failed = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) { category in
                            LabeledContent {
                                NativeLifeAmountField(
                                    title: "Amount", text: binding(category.id),
                                    identifier: "native.overview.trip.category.input."
                                        + category.id.rawValue.uuidString)
                            } label: {
                                Text(verbatim: NativeNameMask.name(category.name, hidden: hidden))
                            }
                        }
                    } footer: {
                        Text(verbatim: trip.definition.budget.currency.code)
                    }
                    if failed {
                        Text.shell("Enter a valid amount.")
                    }
                }
                .lumenSheetTitle("Budget by category")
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
            let order =
                trip.extras.categoryPlan.map(\.category)
                + NativePurchaseCatalog.categories(ledger.book).map(\.id).filter { id in
                    !trip.extras.categoryPlan.contains { $0.category == id }
                }
            for id in order {
                guard let text = amounts[id].flatMap(NativeLifeFormat.optionalText) else { continue }
                guard let money = LocalizedMoneyInput.money(text, currency: currency, locale: locale),
                    let row = NativeTripCategoryBudget.ifValid(category: id, planned: money)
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
