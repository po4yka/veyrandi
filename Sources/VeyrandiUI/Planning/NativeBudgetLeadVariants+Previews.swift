#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    // Prototype (ios-ui-prototype skill): the main budget card in two compositions, for an owner choice.
    //
    // - Specified: the production card. DESIGN.md sections 4 and 5 specify each part of it.
    // - Reference composition: the same card with two parts that section 5 does not specify for this block,
    //   from the reference of 2026-11-23: the budget action at the trailing edge of the header, and a category
    //   share strip of the spending of the period with its rows as the legend.
    //
    // The data is synthetic and the same for both. The category amounts of the strip are a fixed presentation
    // fixture, not a calculation: Core has no category breakdown of a budget period yet. The Edit budget button
    // of the second variant is simulated; in production it opens the budget form, the same route as the
    // Edit budget button of the scope sheet.

    /// One category of the spending of the period, for the prototype strip and its rows.
    private struct PrototypeCategory: Identifiable {
        let id: String
        let money: Money
        let color: CategoryColor
    }

    /// EUR 350.00 in three categories: the spending of `NativeBudgetPreviewFixture.aheadOfPace`.
    private let prototypeCategories: [PrototypeCategory] = [
        ("Groceries", "180.00", CategoryColor.groceries), ("Eating out", "95.00", .eating),
        ("Transport", "75.00", .transport),
    ]
    .compactMap { name, amount, color in
        (try? Money(amount, currency: .eur)).map { PrototypeCategory(id: name, money: $0, color: color) }
    }

    /// The share strip and its rows. The strip and the rows hide their amounts in hidden mode; the strip keeps its
    /// track. The rows are the accessible equivalent of the strip.
    private struct PrototypeShareStrip: View {
        let categories: [PrototypeCategory]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var selection: String?

        private var parts: [LumenStripPart<String>] {
            let total = categories.reduce(Decimal.zero) { $0 + $1.money.amount.decimalValue }
            guard total > 0 else { return [] }
            return categories.map {
                let share = NSDecimalNumber(decimal: $0.money.amount.decimalValue / total).doubleValue
                return LumenStripPart(key: $0.id, fraction: share, color: OverviewColors.category($0.color))
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenCategoryStrip(parts: hidden ? [] : parts, selection: $selection) { _, _ in EmptyView() }
                if hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                } else {
                    ForEach(categories) { category in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle().fill(OverviewColors.category(category.color)).frame(width: 8, height: 8)
                                .accessibilityHidden(true)
                            Text(verbatim: category.id)
                            Spacer(minLength: 8)
                            Text(verbatim: Localizer(locale: locale).money(category.money)).monospacedDigit()
                        }
                        .font(.subheadline)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    /// The comparison: one native selector above the card, and the card of the selected variant.
    private struct NativeBudgetLeadVariants: View {
        enum Variant: String, CaseIterable, Identifiable {
            case specified = "Specified"
            case reference = "Reference composition"
            var id: Self { self }
        }

        @State private var variant: Variant = .specified
        private let built = NativeBudgetPreviewFixture.lead(expenses: NativeBudgetPreviewFixture.aheadOfPace)

        var body: some View {
            NativeBudgetLeadPreviewHost {
                if let built {
                    switch variant {
                    case .specified:
                        NativePlanningLeadBlock(lead: built.lead, plan: built.plan, shares: built.shares)
                    case .reference:
                        NativeBudgetLeadCard(lead: built.lead, name: "Food", shares: built.shares) {
                            Button {
                                // Simulated: production opens the budget form here.
                            } label: {
                                Label {
                                    Text.shell("Edit budget")
                                } icon: {
                                    Image(systemName: "slider.horizontal.3")
                                }
                                .font(.subheadline)
                                .frame(minHeight: 44)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.borderless)
                        } extra: {
                            PrototypeShareStrip(categories: prototypeCategories)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top) {
                Picker(selection: $variant) {
                    ForEach(Variant.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
            }
        }
    }

    #Preview("Budget card variants") { NativeBudgetLeadVariants() }

    #Preview("Budget card variants, dark") { NativeBudgetLeadVariants().preferredColorScheme(.dark) }

    #Preview("Budget card variants, hidden") { NativeBudgetLeadVariants().environment(\.amountsHidden, true) }
#endif
