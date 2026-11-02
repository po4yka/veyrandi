#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic totals in EUR. Assets 12979.00, liabilities 1920.00, and net worth 11059.00 give the net worth
    /// 11059/12979 of the bar and the liabilities 1920/12979. The overdrawn case has assets 1000.00, liabilities
    /// 1500.00, and net worth -500.00, so the liabilities fill the bar. The debt-free case has assets 950.00 and
    /// no liability, so the net worth fills the bar. A liability of 40.00 against assets of 12979.00 is shorter
    /// than its cap and stays out of the bar, but the key still names it. The missing case has no asset total.
    private enum BalanceBarPreviewFixture {
        static func shares(_ assets: String?, _ debts: String?, _ net: String?) -> NativeCapitalBalanceShares? {
            func money(_ amount: String?) -> Money? { amount.flatMap { try? Money($0, currency: .eur) } }
            return NativeCapitalBalanceShares(assets: money(assets), liabilities: money(debts), netWorth: money(net))
        }

        static var rows: [(name: String, shares: NativeCapitalBalanceShares?, incomplete: Bool)] {
            [
                ("Assets with a liability", shares("12979.00", "1920.00", "11059.00"), false),
                ("Overdrawn", shares("1000.00", "1500.00", "-500.00"), false),
                ("No liability", shares("950.00", "0.00", "950.00"), false),
                ("Liability shorter than its cap", shares("12979.00", "40.00", "12939.00"), false),
                ("Asset total unavailable", shares(nil, "1920.00", nil), true),
                ("No assets", shares("0.00", "0.00", "0.00"), false),
            ]
        }
    }

    private struct BalanceBarPreviewHost: View {
        var body: some View {
            List {
                ForEach(Array(BalanceBarPreviewFixture.rows.enumerated()), id: \.offset) { _, row in
                    Section {
                        NativeCapitalBalanceBar(shares: row.shares, isIncomplete: row.incomplete)
                            .padding(.vertical, 4)
                    } header: {
                        Text(verbatim: row.name)
                    }
                }
            }
        }
    }

    #Preview("Balance bars") {
        BalanceBarPreviewHost()
    }

    #Preview("Amounts hidden") {
        BalanceBarPreviewHost().environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        BalanceBarPreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        BalanceBarPreviewHost().environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 620)) {
        BalanceBarPreviewHost()
    }
#endif
