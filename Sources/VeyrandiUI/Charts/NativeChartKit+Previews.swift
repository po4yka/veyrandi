#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private enum ChartKitPreviewFixture {
        static let tracks: [(name: String, fraction: Double?)] = [
            ("67 percent", 2.0 / 3.0), ("100 percent", 1), ("A valid zero", 0),
            ("2 percent, shorter than the cap", 0.02),
            ("A missing value", nil),
        ]

        static var month: Money? { Money.ifValid("1920.00", currency: .eur) }
        static var change: Money? { Money.ifValid("-120.00", currency: .eur) }
    }

    private struct ChartKitPreviewHost: View {
        var body: some View {
            List {
                Section {
                    ForEach(Array(ChartKitPreviewFixture.tracks.enumerated()), id: \.offset) { _, track in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: track.name).font(.caption)
                            NativeShareTrack(fraction: track.fraction)
                        }
                    }
                    NativeShareTrack(fraction: 2.0 / 3.0, color: OverviewColors.category(nil), height: 8)
                } header: {
                    Text(verbatim: "Share track")
                }
                Section {
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: ChartKitPreviewFixture.month,
                        caption: "1 to 24 September")
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: ChartKitPreviewFixture.month,
                        estimated: true,
                        caption: "1 to 24 September"
                    ) {
                        Text(verbatim: "Planned 400.00 for the month").font(.caption)
                    }
                    NativeChartReadout(
                        label: Text(verbatim: "Change since August"), money: ChartKitPreviewFixture.change,
                        signed: true,
                        caption: "31 August to 24 September")
                    NativeChartReadout(
                        label: Text(verbatim: "Spent in September"), money: nil, caption: "Unavailable")
                } header: {
                    Text(verbatim: "Readout")
                }
                Section {
                    NativePlannedStripes(color: OverviewColors.secondaryLabel)
                        .frame(height: 24)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                } header: {
                    Text(verbatim: "Planned stripes")
                }
            }
        }
    }

    #Preview("Share tracks, readouts, and stripes") {
        ChartKitPreviewHost()
    }

    #Preview("Amounts hidden") {
        ChartKitPreviewHost().environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        ChartKitPreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        ChartKitPreviewHost().environment(\.dynamicTypeSize, .accessibility3)
    }
#endif
