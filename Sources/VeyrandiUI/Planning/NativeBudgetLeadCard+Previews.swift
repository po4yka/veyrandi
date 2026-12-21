#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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

    struct NativeBudgetLeadPreviewCard: View {
        let expenses: [NativeBudgetPreviewFixture.Expense]
        var planned: (amount: String, currency: Currency)?

        private func makeFixture() throws -> NativeBudgetPreviewFixture.Lead {
            try NativeBudgetPreviewFixture.lead(expenses: expenses, planned: planned)
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { built in
                NativePlanningLeadBlock(lead: built.lead, plan: built.plan) { _ in }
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
