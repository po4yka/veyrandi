#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct PaceChartPreviewHost: View {
        let make: () throws -> NativeBudgetPace

        var body: some View {
            NativePreviewFixture(make) { pace in
                List {
                    Section {
                        NativeBudgetPaceChart(pace: pace, today: FinancialDate.ifValid(year: 2026, month: 9, day: 24))
                    } header: {
                        Text.shell("Cumulative spending")
                    }
                    Section { Text(verbatim: "Section end") }
                }
            }
        }
    }

    #Preview("Under the limit") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit)
            })
    }

    #Preview("Over the limit") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
            })
    }

    #Preview("Past period") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(
                    limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit, today: (10, 5))
            })
    }

    #Preview("Nothing spent yet") {
        PaceChartPreviewHost(make: { try NativeBudgetPreviewFixture.pace(limit: "400", expenses: []) })
    }

    #Preview("Incomplete inputs") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: nil, expenses: NativeBudgetPreviewFixture.underTheLimit)
            })
    }

    #Preview("Unavailable") {
        PaceChartPreviewHost(
            make: { try NativeBudgetPreviewFixture.pace(limit: "400", expenses: [], inactive: true) })
    }

    #Preview("Amounts hidden") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
            }
        )
        .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
            }
        )
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit)
            }
        )
        .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 520)) {
        PaceChartPreviewHost(
            make: {
                try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
            })
    }

    private struct DaysListPreviewHost: View {
        let make: () throws -> NativeBudgetPace

        var body: some View {
            NativePreviewFixture(make) { pace in
                NavigationStack {
                    NativeBudgetPaceDaysList(pace: pace, today: FinancialDate.ifValid(year: 2026, month: 9, day: 24))
                }
            }
        }
    }

    private enum DaysListPreviewPace {
        static func underTheLimit() throws -> NativeBudgetPace {
            try NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit)
        }
    }

    #Preview("Days as a list") {
        DaysListPreviewHost(make: DaysListPreviewPace.underTheLimit)
    }

    #Preview("Days as a list, Russian, hidden") {
        DaysListPreviewHost(make: DaysListPreviewPace.underTheLimit)
            .environment(\.locale, Locale(identifier: "ru_RU")).environment(\.amountsHidden, true)
    }

    #Preview("Days as a list, accessibility size") {
        DaysListPreviewHost(make: DaysListPreviewPace.underTheLimit)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("Days as a list, nothing spent") {
        DaysListPreviewHost(make: { try NativeBudgetPreviewFixture.pace(limit: "400", expenses: []) })
    }
#endif
