#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct BudgetBarPreviewHost: View {
        let rows: () throws -> [(name: String, shares: NativeBudgetBarShares)]

        var body: some View {
            NativePreviewFixture(rows) { rows in
                List {
                    Section {
                        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                            NativeBudgetRowLabel(name: row.name, shares: row.shares)
                        }
                    }
                }
            }
        }
    }

    private enum BudgetBarPreviewRows {
        static func loaded() throws -> [(name: String, shares: NativeBudgetBarShares)] {
            [
                ("Groceries and household", try NativeBudgetPreviewFixture.bar(limit: "250", spent: "243.10")),
                ("Eating out", try NativeBudgetPreviewFixture.bar(limit: "120", spent: "168.40")),
                ("Travel", try NativeBudgetPreviewFixture.bar(limit: "250", spent: nil)),
                ("Groceries", try NativeBudgetPreviewFixture.bar(limit: "250", spent: "180", category: true)),
            ]
        }

        static func incomplete() throws -> [(name: String, shares: NativeBudgetBarShares)] {
            [
                ("Food", try NativeBudgetPreviewFixture.bar(limit: nil, spent: "10")),
                ("Old budget", try NativeBudgetPreviewFixture.bar(limit: "250", spent: nil, inactive: true)),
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
