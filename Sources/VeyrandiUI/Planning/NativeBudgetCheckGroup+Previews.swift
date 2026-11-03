#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Check group and the Cover preview with synthetic EUR amounts from the budget mockup: the envelopes
    /// Groceries 250.00, Eating out 120.00 with 168.40 spent, and Transport 30.00 add up to 400.00. Income is
    /// 300.00, eligible cash is 250.00, and two categories without an envelope spent 42.50. Cover moves 5.00 from
    /// Groceries to Eating out.
    private enum NativeBudgetCheckPreviewData {
        static func money(_ amount: String) -> Money {
            (try? Money(amount, currency: .eur)) ?? Money(.zero, currency: .eur)
        }

        static var warnings: [NativeBudgetWarning] {
            [
                .init(kind: .overIncome(limits: money("400"), income: money("300"))),
                .init(kind: .overCash(limits: money("400"), cash: money("250"))),
                .init(
                    kind: .belowSpent(rule: .init(), name: "Eating out", spent: money("168.40"), limit: money("120"))),
                .init(kind: .unbudgeted(count: 2, spent: money("42.50"))),
            ]
        }
    }

    private struct NativeBudgetCheckPreviewHost: View {
        let warnings: [NativeBudgetWarning]
        var body: some View { Form { NativeBudgetCheckGroup(warnings: warnings) } }
    }

    private struct NativeBudgetCoverPreviewHost: View {
        var body: some View {
            NativeBudgetCoverPreview(
                amount: NativeBudgetCheckPreviewData.money("5"), source: "Groceries", destination: "Eating out",
                sourceBefore: NativeBudgetCheckPreviewData.money("250"),
                sourceAfter: NativeBudgetCheckPreviewData.money("245"),
                destinationBefore: NativeBudgetCheckPreviewData.money("120"),
                destinationAfter: NativeBudgetCheckPreviewData.money("125"),
                total: NativeBudgetCheckPreviewData.money("400"))
        }
    }

    #Preview("Check with warnings") {
        NativeBudgetCheckPreviewHost(warnings: NativeBudgetCheckPreviewData.warnings)
    }

    #Preview("Check without warnings") {
        NativeBudgetCheckPreviewHost(warnings: [])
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
