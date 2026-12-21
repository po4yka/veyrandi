#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum ChartKitPreviewFixture {
        static let tracks: [(name: String, fraction: Double?)] = [
            ("67 percent", 2.0 / 3.0), ("100 percent", 1), ("A valid zero", 0),
            ("2 percent, shorter than the cap", 0.02),
            ("A missing value", nil),
        ]
    }

    private struct ChartKitPreviewHost: View {
        var body: some View {
            List {
                Section {
                    ForEach(Array(ChartKitPreviewFixture.tracks.enumerated()), id: \.offset) { _, track in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: track.name).font(Font.allo(.caption))
                            NativeShareTrack(fraction: track.fraction)
                        }
                    }
                    NativeShareTrack(fraction: 2.0 / 3.0, color: OverviewColors.category(nil), height: 8)
                } header: {
                    Text(verbatim: "Share track")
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

    #Preview("Share tracks and stripes") {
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
