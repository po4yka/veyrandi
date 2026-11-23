#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Previews of the main budget card of Planning on the veil above the light, from `NativeBudgetPreviewFixture`:
    /// on pace, ahead of even pace, over, a planned payment, a planned payment with no rate, nothing spent, hidden
    /// amounts, loading, Russian, an accessibility size, and dark appearance.
    struct NativeBudgetLeadPreviewHost<Card: View>: View {
        @ViewBuilder let card: Card

        var body: some View {
            List {
                Section { card }
                Section { Text(verbatim: "Food").foregroundStyle(Color.primary) }
            }
            .lumenListRows()
            .scrollContentBackground(.hidden)
            .background {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: .neutral)
            }
        }
    }

    /// The card of the production block for one fixture case.
    struct NativeBudgetLeadPreviewCard: View {
        let expenses: [NativeBudgetPreviewFixture.Expense]
        var planned: (amount: String, currency: Currency)?

        var body: some View {
            if let built = NativeBudgetPreviewFixture.lead(expenses: expenses, planned: planned) {
                NativePlanningLeadBlock(lead: built.lead, plan: built.plan, shares: built.shares)
            } else {
                Text(verbatim: "The preview data could not be built.")
            }
        }
    }

    #Preview("On pace") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.underTheLimit) }
    }

    #Preview("Ahead of even pace") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.aheadOfPace) }
    }

    #Preview("Over") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.overTheLimit) }
    }

    #Preview("Planned payment") {
        NativeBudgetLeadPreviewHost {
            NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.underTheLimit, planned: ("100", .eur))
        }
    }

    #Preview("Planned payment with no rate") {
        NativeBudgetLeadPreviewHost {
            NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.underTheLimit, planned: ("100", .usd))
        }
    }

    #Preview("Nothing spent") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: []) }
    }

    #Preview("Amounts hidden") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.aheadOfPace) }
            .environment(\.amountsHidden, true)
    }

    #Preview("Loading") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadLoading(name: "Food") }
    }

    #Preview("Russian") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.aheadOfPace) }
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.aheadOfPace) }
            .dynamicTypeSize(.accessibility3)
    }

    #Preview("Dark") {
        NativeBudgetLeadPreviewHost { NativeBudgetLeadPreviewCard(expenses: NativeBudgetPreviewFixture.overTheLimit) }
            .preferredColorScheme(.dark)
    }
#endif
