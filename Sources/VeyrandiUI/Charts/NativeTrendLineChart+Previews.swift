#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// Synthetic EUR balances; the current period is September 2026. The loaded series is 3200.00 on 31 August (the
    /// earlier period) and 2400.00 on 7 September, 2650.00 on 14 September, 2900.00 on 21 September, and 2900.00 on
    /// 24 September, so August draws neutral, September tinted and heavier, and the line ends with a dot on the 24th.
    /// The missing series has no value on 14 September, so the line breaks there and no change is inferred across the
    /// gap. The negative series is 300.00, -120.00, -420.00, 150.00, and 90.00 on the same days, so the plot spans
    /// zero. The empty series has no point.
    private enum TrendLinePreviewFixture {
        static let days: [FinancialDate] = [(8, 31), (9, 7), (9, 14), (9, 21), (9, 24)].compactMap {
            try? FinancialDate(year: 2026, month: $0.0, day: $0.1)
        }

        /// Points from the amounts in date order; a `nil` amount is a missing snapshot. Every spoken text comes from
        /// the formatter, as in the screens.
        static func points(_ amounts: [String?], locale: Locale) -> [NativeTrendPoint] {
            zip(days, amounts).map { day, amount in
                let money = amount.flatMap { try? Money($0, currency: .eur) }
                return NativeTrendPoint(
                    day: day, value: money.map { OverviewPresentation.geometry($0) }, isCurrent: day.month == 9,
                    spoken: money.map { OverviewPresentation.spoken($0, estimated: false, locale: locale) } ?? "")
            }
        }

        static let loaded: [String?] = ["3200.00", "2400.00", "2650.00", "2900.00", "2900.00"]
        static let missing: [String?] = ["3200.00", "2400.00", nil, "2900.00", "2900.00"]
        static let negative: [String?] = ["300.00", "-120.00", "-420.00", "150.00", "90.00"]
    }

    /// The chart in a padded column with the selection in a state. A tile has no binding, so it takes no gesture.
    private struct TrendLinePreviewHost: View {
        let amounts: [String?]
        var compact = false
        var showsMarks = false
        var includeZero = false
        @State private var selection: FinancialDate?
        @Environment(\.locale) private var locale

        init(
            _ amounts: [String?], compact: Bool = false, showsMarks: Bool = false, includeZero: Bool = false,
            selected: FinancialDate? = nil
        ) {
            self.amounts = amounts
            self.compact = compact
            self.showsMarks = showsMarks
            self.includeZero = includeZero
            _selection = State(initialValue: selected)
        }

        /// The gridline labels of the chart axis, in whole units of EUR.
        private func axisLabels(_ points: [NativeTrendPoint]) -> NativeAmountAxisLabels {
            let axis = NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: includeZero)
            return NativeAmountAxisLabels(ticks: axis.ticks, currency: .eur, locale: locale, notation: .wholeUnits)
        }

        var body: some View {
            let points = TrendLinePreviewFixture.points(amounts, locale: locale)
            let labels = axisLabels(points)
            NativeTrendLineChart(
                points: points, selection: compact ? nil : $selection, title: "Balance history", compact: compact,
                showsMarks: showsMarks,
                axisDays: [TrendLinePreviewFixture.days.first, TrendLinePreviewFixture.days.last].compactMap { $0 },
                axisText: { labels($0) }, includeZero: includeZero
            )
            .frame(height: compact ? 56 : 160)
            .padding()
        }
    }

    /// The chart on a veil above the light, as a screen shows it, with the readout of the selected point above the
    /// plot. The glass marker samples the veil and the light below it. A hosted snapshot draws no glass, so check
    /// these states in the canvas or on the Simulator.
    struct TrendLineMarkerStage: View {
        let selectedIndex: Int?
        /// The selection comes and goes every 1.5 s, so the arrival and the exit of the marker show.
        var cycles = false
        @State private var selection: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        init(selectedIndex: Int?, cycles: Bool = false) {
            self.selectedIndex = selectedIndex
            self.cycles = cycles
            _selection = State(initialValue: selectedIndex.map { TrendLinePreviewFixture.days[$0] })
        }

        var body: some View {
            let points = TrendLinePreviewFixture.points(TrendLinePreviewFixture.loaded, locale: locale)
            let selected = points.first { $0.day == selection }
            let axis = NativeChartGeometry.axis(values: points.compactMap(\.value), includeZero: false)
            let labels = NativeAmountAxisLabels(
                ticks: axis.ticks, currency: .eur, locale: locale, notation: .wholeUnits)
            ZStack(alignment: .top) {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: .neutral)
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        let shown = selected ?? points.last
                        Text(
                            shown.flatMap { NativeFinancialDay.display($0.day) } ?? .now,
                            format: .dateTime.day().month().year()
                        )
                        .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        Text(verbatim: hidden ? "Amounts are hidden" : shown?.spoken ?? "")
                            .font(.title3.weight(.semibold)).monospacedDigit()
                    }
                    NativeTrendLineChart(
                        points: points, selection: $selection, title: "Balance history", showsMarks: true,
                        axisDays: [TrendLinePreviewFixture.days.first, TrendLinePreviewFixture.days.last]
                            .compactMap { $0 },
                        axisText: { labels($0) }
                    )
                    .frame(height: 160)
                }
                .lumenCard()
                .padding(.horizontal, Lumen.pageMargin)
                .padding(.top, 120)
            }
            .task {
                while cycles, !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1.5))
                    selection = selection == nil ? selectedIndex.map { TrendLinePreviewFixture.days[$0] } : nil
                }
            }
        }
    }

    #Preview("Marker at the start") { TrendLineMarkerStage(selectedIndex: 0) }
    #Preview("Marker in the middle") { TrendLineMarkerStage(selectedIndex: 2) }
    #Preview("Marker at the end") { TrendLineMarkerStage(selectedIndex: 4) }
    #Preview("Marker in the middle, dark") { TrendLineMarkerStage(selectedIndex: 2).preferredColorScheme(.dark) }
    /// Reduce Motion is a system setting that a preview cannot set. Turn it on for the device of the canvas or the
    /// Simulator: the marker then only fades.
    #Preview("Marker arrives and leaves, for Reduce Motion") {
        TrendLineMarkerStage(selectedIndex: 2, cycles: true)
    }
    #Preview("Marker with amounts hidden") {
        TrendLineMarkerStage(selectedIndex: 2).environment(\.amountsHidden, true)
    }

    #Preview("Neutral August and tinted September") {
        TrendLinePreviewHost(TrendLinePreviewFixture.loaded)
    }

    #Preview("Marks and a selection") {
        TrendLinePreviewHost(
            TrendLinePreviewFixture.loaded, showsMarks: true, selected: TrendLinePreviewFixture.days[2])
    }

    #Preview("A missing value breaks the line") {
        TrendLinePreviewHost(TrendLinePreviewFixture.missing, showsMarks: true)
    }

    #Preview("Crosses zero") {
        TrendLinePreviewHost(TrendLinePreviewFixture.negative, includeZero: true)
    }

    #Preview("Empty") {
        TrendLinePreviewHost([])
    }

    #Preview("Tile") {
        TrendLinePreviewHost(TrendLinePreviewFixture.loaded, compact: true)
    }

    #Preview("Amounts hidden") {
        TrendLinePreviewHost(TrendLinePreviewFixture.loaded, selected: TrendLinePreviewFixture.days[2])
            .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        TrendLinePreviewHost(TrendLinePreviewFixture.loaded)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        TrendLinePreviewHost(TrendLinePreviewFixture.loaded)
            .environment(\.dynamicTypeSize, .accessibility3)
    }
#endif
