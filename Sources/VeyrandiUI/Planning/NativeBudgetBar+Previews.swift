#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct BudgetBarPreviewHost: View {
        let rows: [(name: String, shares: NativeBudgetBarShares?)]

        var body: some View {
            List {
                Section {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        if let shares = row.shares {
                            NativeBudgetRowLabel(name: row.name, shares: shares)
                        } else {
                            Text(verbatim: "The preview data could not be built.")
                        }
                    }
                }
            }
        }
    }

    private enum BudgetBarPreviewRows {
        static var loaded: [(name: String, shares: NativeBudgetBarShares?)] {
            [
                ("Groceries and household", NativeBudgetPreviewFixture.bar(limit: "250", spent: "243.10")),
                ("Eating out", NativeBudgetPreviewFixture.bar(limit: "120", spent: "168.40")),
                ("Travel", NativeBudgetPreviewFixture.bar(limit: "250", spent: nil)),
                ("Groceries", NativeBudgetPreviewFixture.bar(limit: "250", spent: "180", category: true)),
            ]
        }

        static var incomplete: [(name: String, shares: NativeBudgetBarShares?)] {
            [
                ("Food", NativeBudgetPreviewFixture.bar(limit: nil, spent: "10")),
                ("Old budget", NativeBudgetPreviewFixture.bar(limit: "250", spent: nil, inactive: true)),
            ]
        }
    }

    #Preview("Within, over, empty, category") {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.loaded)
    }

    #Preview("Incomplete inputs and unavailable") {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.incomplete)
    }

    #Preview("Amounts hidden") {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.loaded).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.loaded).environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.loaded).environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 420)) {
        BudgetBarPreviewHost(rows: BudgetBarPreviewRows.loaded)
    }
#endif
