#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// Synthetic tile data in EUR; today is 24 September 2026. The six months are April to September.
    ///
    /// - Gains: the monthly changes 530.00, 510.00, 430.00, 340.00, 223.22, and 2075.78, all above zero.
    /// - Loss month: the changes 530.00, -1334.22, 430.00, 0.00, 223.22, and 2075.78. May hangs below the zero
    ///   line, the other columns rise from it, and July is a valid zero that draws its track only.
    /// - Missing month: the change of June is unavailable, because the June net worth is incomplete, so its track is
    ///   dashed.
    /// - Liabilities: 2520.00 on 30 April down to 1920.00 on 24 September, with a missing June in the second line.
    private enum CapitalTilePreviewFixture {
        static let dates: [FinancialDate] = [(4, 30), (5, 31), (6, 30), (7, 31), (8, 31), (9, 24)]
            .compactMap { try? FinancialDate(year: 2026, month: $0.0, day: $0.1) }

        static func money(_ amount: String?) -> Money? { amount.flatMap { try? Money($0, currency: .eur) } }

        static func months(_ changes: [String?]) -> [NativeNetWorthTileMonth] {
            zip(dates, changes).map { NativeNetWorthTileMonth(date: $0, change: money($1)) }
        }

        static var gains: [NativeNetWorthTileMonth] {
            months(["530.00", "510.00", "430.00", "340.00", "223.22", "2075.78"])
        }

        static var loss: [NativeNetWorthTileMonth] {
            months(["530.00", "-1334.22", "430.00", "0.00", "223.22", "2075.78"])
        }

        static var missing: [NativeNetWorthTileMonth] {
            months(["530.00", "510.00", nil, "340.00", "223.22", "2075.78"])
        }

        /// The liabilities as the Liabilities tile maps them; the last point is today, the current period.
        static func line(_ amounts: [String?]) -> [NativeTrendPoint] {
            zip(dates, amounts).enumerated().map { index, pair in
                let value = money(pair.1).map { OverviewPresentation.geometry($0) }
                return NativeTrendPoint(
                    day: pair.0, value: value, isCurrent: index == dates.count - 1,
                    spoken: pair.1 ?? "Unavailable")
            }
        }

        static var falling: [NativeTrendPoint] {
            line(["2520.00", "2520.00", "2220.00", "2220.00", "1920.00", "1920.00"])
        }

        static var missingJune: [NativeTrendPoint] {
            line(["2520.00", "2520.00", nil, "2220.00", "1920.00", "1920.00"])
        }
    }

    /// A tile-sized frame: 100 pt high on the secondary background, as the Overview tile draws it.
    private struct TileFrame<Content: View>: View {
        let title: String
        @ViewBuilder let content: Content

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                content.frame(height: 100)
            }
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 22))
        }
    }

    private struct CapitalTilePreviewHost: View {
        var body: some View {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12)], spacing: 12) {
                    TileFrame(title: "Gains") { NativeNetWorthTileColumns(months: CapitalTilePreviewFixture.gains) }
                    TileFrame(title: "Loss month") { NativeNetWorthTileColumns(months: CapitalTilePreviewFixture.loss) }
                    TileFrame(title: "Missing month") {
                        NativeNetWorthTileColumns(months: CapitalTilePreviewFixture.missing)
                    }
                    TileFrame(title: "Liabilities") {
                        NativeLiabilitiesTileLine(points: CapitalTilePreviewFixture.falling)
                    }
                    TileFrame(title: "Liabilities, missing June") {
                        NativeLiabilitiesTileLine(points: CapitalTilePreviewFixture.missingJune)
                    }
                }
                .padding(16)
            }
        }
    }

    #Preview("Net worth and Liabilities tiles") {
        CapitalTilePreviewHost()
    }

    #Preview("Amounts hidden") {
        CapitalTilePreviewHost().environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        CapitalTilePreviewHost().environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Dark") {
        CapitalTilePreviewHost().preferredColorScheme(.dark)
    }

    #Preview("Accessibility size") {
        CapitalTilePreviewHost().environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 460)) {
        CapitalTilePreviewHost()
    }
#endif
