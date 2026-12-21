#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct PrototypeCategory: Identifiable {
        let id: String
        let money: Money
        let color: CategoryColor
    }

    private func prototypeCategories() throws -> [PrototypeCategory] {
        try [
            ("Groceries", "180.00", CategoryColor.groceries), ("Eating out", "95.00", .eating),
            ("Transport", "75.00", .transport),
        ]
        .map { name, amount, color in
            PrototypeCategory(id: name, money: try Money(amount, currency: .eur), color: color)
        }
    }

    private struct PrototypeShareStrip: View {
        let categories: [PrototypeCategory]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var selection: String?

        private var parts: [LumenStripPart<String>] {
            let total = categories.reduce(Decimal.zero) { $0 + $1.money.amount.decimalValue }
            guard total > 0 else { return [] }
            return categories.map {
                let share = NativeChartValue.plotted($0.money.amount.decimalValue / total)
                return LumenStripPart(key: $0.id, fraction: share, color: OverviewColors.category($0.color))
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenCategoryStrip(parts: hidden ? [] : parts, selection: $selection) { _, _ in EmptyView() }
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                } else {
                    ForEach(categories) { category in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle().fill(OverviewColors.category(category.color)).frame(width: 8, height: 8)
                                .accessibilityHidden(true)
                            Text(verbatim: category.id)
                            Spacer(minLength: 8)
                            Text(verbatim: Localizer(locale: locale).money(category.money)).monospacedDigit()
                        }
                        .font(Font.allo(.subheadline))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private struct NativeBudgetLeadVariants: View {
        enum Variant: String, CaseIterable, Identifiable {
            case specified = "Specified"
            case reference = "Reference composition"
            var id: Self { self }
        }

        @State private var variant: Variant = .specified

        private static func make() throws -> (
            built: (lead: NativePlanningLead, plan: BudgetPlan, shares: NativeBudgetBarShares),
            categories: [PrototypeCategory]
        ) {
            (
                try NativeBudgetPreviewFixture.lead(expenses: NativeBudgetPreviewFixture.aheadOfPace),
                try prototypeCategories()
            )
        }

        var body: some View {
            NativePreviewFixture(Self.make) { fixture in
                let built = fixture.built
                NativeBudgetLeadPreviewHost {
                    switch variant {
                    case .specified:
                        NativePlanningLeadBlock(lead: built.lead, plan: built.plan) { _ in }
                    case .reference:
                        NativeBudgetLeadCard(lead: built.lead, name: "Food") {
                            Button {
                            } label: {
                                Label {
                                    Text.shell("Edit budget")
                                } icon: {
                                    Image(systemName: "slider.horizontal.3")
                                }
                                .font(Font.allo(.subheadline))
                                .frame(minHeight: 44)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.borderless)
                        } extra: {
                            PrototypeShareStrip(categories: fixture.categories)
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
    }

    #Preview("Budget card variants") { NativeBudgetLeadVariants() }

    #Preview("Budget card variants, dark") { NativeBudgetLeadVariants().preferredColorScheme(.dark) }

    #Preview("Budget card variants, hidden") { NativeBudgetLeadVariants().environment(\.amountsHidden, true) }
#endif
