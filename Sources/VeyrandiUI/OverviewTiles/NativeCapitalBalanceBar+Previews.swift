#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum BalanceBarPreviewFixture {
        static func shares(_ assets: String?, _ debts: String?, _ net: String?) -> NativeCapitalBalanceShares? {
            func money(_ amount: String?) -> Money? { amount.flatMap { Money.ifValid($0, currency: .eur) } }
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
