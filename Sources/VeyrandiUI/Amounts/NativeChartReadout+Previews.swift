#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum ChartReadoutPreviewFixture {
        static var month: Money? { Money.ifValid("1920.00", currency: .eur) }
        static var change: Money? { Money.ifValid("-120.00", currency: .eur) }
    }

    private struct ChartReadoutPreviewHost: View {
        var body: some View {
            List {
                Section {
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: ChartReadoutPreviewFixture.month,
                        caption: "1 to 24 September")
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: ChartReadoutPreviewFixture.month,
                        estimated: true,
                        caption: "1 to 24 September"
                    ) {
                        Text(verbatim: "Planned 400.00 for the month").font(Font.allo(.caption))
                    }
                    NativeChartReadout(
                        label: Text(verbatim: "Change since August"), money: ChartReadoutPreviewFixture.change,
                        signed: true,
                        caption: "31 August to 24 September")
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: nil, caption: "Unavailable")
                } header: {
                    Text(verbatim: "Readout")
                }
            }
        }
    }

    #Preview("Readouts") {
        ChartReadoutPreviewHost()
    }

    #Preview("Amounts hidden") {
        ChartReadoutPreviewHost().environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        ChartReadoutPreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        ChartReadoutPreviewHost().environment(\.dynamicTypeSize, .accessibility3)
    }
#endif
