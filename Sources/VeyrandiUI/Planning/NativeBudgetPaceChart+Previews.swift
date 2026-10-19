#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Previews of the pace chart and its days list, from `NativeBudgetPreviewFixture` (under the limit, over the
    /// limit, past period, nothing spent, incomplete inputs, unavailable, hidden amounts, Russian, an accessibility
    /// size, and iPad width; the days list in two sizes and two states).

    private struct PaceChartPreviewHost: View {
        let pace: NativeBudgetPace?

        var body: some View {
            List {
                Section {
                    if let pace {
                        NativeBudgetPaceChart(pace: pace)
                    } else {
                        Text(verbatim: "The preview data could not be built.")
                    }
                } header: {
                    Text.shell("Cumulative spending")
                }
                Section { Text(verbatim: "Section end") }
            }
        }
    }

    #Preview("Under the limit") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit))
    }

    #Preview("Over the limit") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit))
    }

    #Preview("Past period") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(
                limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit, today: (10, 5)))
    }

    #Preview("Nothing spent yet") {
        PaceChartPreviewHost(pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: []))
    }

    #Preview("Incomplete inputs") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: nil, expenses: NativeBudgetPreviewFixture.underTheLimit))
    }

    #Preview("Unavailable") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: [], inactive: true))
    }

    #Preview("Amounts hidden") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
        )
        .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit)
        )
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit)
        )
        .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 520)) {
        PaceChartPreviewHost(
            pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.overTheLimit))
    }

    private struct DaysListPreviewHost: View {
        let pace: NativeBudgetPace?

        var body: some View {
            NavigationStack {
                if let pace { NativeBudgetPaceDaysList(pace: pace) }
            }
        }
    }

    private enum DaysListPreviewPace {
        static var underTheLimit: NativeBudgetPace? {
            NativeBudgetPreviewFixture.pace(limit: "400", expenses: NativeBudgetPreviewFixture.underTheLimit)
        }
    }

    #Preview("Days as a list") {
        DaysListPreviewHost(pace: DaysListPreviewPace.underTheLimit)
    }

    #Preview("Days as a list, Russian, hidden") {
        DaysListPreviewHost(pace: DaysListPreviewPace.underTheLimit)
            .environment(\.locale, Locale(identifier: "ru_RU")).environment(\.amountsHidden, true)
    }

    #Preview("Days as a list, accessibility size") {
        DaysListPreviewHost(pace: DaysListPreviewPace.underTheLimit)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("Days as a list, nothing spent") {
        DaysListPreviewHost(pace: NativeBudgetPreviewFixture.pace(limit: "400", expenses: []))
    }
#endif
