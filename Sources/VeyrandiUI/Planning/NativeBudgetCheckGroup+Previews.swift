#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum NativeBudgetCheckPreviewData {
        static func money(_ amount: String) throws -> Money {
            try Money(amount, currency: .eur)
        }

        static func warnings() throws -> [NativeBudgetWarning] {
            try [
                .init(kind: .overIncome(limits: money("400"), income: money("300"))),
                .init(kind: .overCash(limits: money("400"), cash: money("250"))),
                .init(
                    kind: .belowSpent(rule: .init(), name: "Eating out", spent: money("168.40"), limit: money("120"))),
                .init(kind: .unbudgeted(count: 2, spent: money("42.50"))),
            ]
        }
    }

    private struct NativeBudgetCheckPreviewHost: View {
        let warnings: () throws -> [NativeBudgetWarning]
        var body: some View {
            NativePreviewFixture(warnings) { warnings in Form { NativeBudgetCheckGroup(warnings: warnings) } }
        }
    }

    private struct NativeBudgetCoverPreviewHost: View {
        private func makeAmounts() throws -> [Money] {
            try ["5", "250", "245", "120", "125", "400"].map(NativeBudgetCheckPreviewData.money)
        }

        var body: some View {
            NativePreviewFixture(makeAmounts) { amounts in
                NativeBudgetCoverPreview(
                    amount: amounts[0], source: "Groceries", destination: "Eating out",
                    sourceBefore: amounts[1], sourceAfter: amounts[2], destinationBefore: amounts[3],
                    destinationAfter: amounts[4], total: amounts[5])
            }
        }
    }

    #Preview("Check with warnings") {
        NativeBudgetCheckPreviewHost(warnings: NativeBudgetCheckPreviewData.warnings)
    }

    #Preview("Check without warnings") {
        NativeBudgetCheckPreviewHost(warnings: { [] })
    }

    #Preview("Check, amounts hidden") {
        NativeBudgetCheckPreviewHost(warnings: NativeBudgetCheckPreviewData.warnings).environment(\.amountsHidden, true)
    }

    #Preview("Check, Russian") {
        NativeBudgetCheckPreviewHost(warnings: NativeBudgetCheckPreviewData.warnings)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Check, accessibility size") {
        NativeBudgetCheckPreviewHost(warnings: NativeBudgetCheckPreviewData.warnings)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("Cover preview") {
        NativeBudgetCoverPreviewHost()
    }

    #Preview("Cover preview, Russian") {
        NativeBudgetCoverPreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }
#endif
