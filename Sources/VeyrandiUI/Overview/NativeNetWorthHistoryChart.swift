#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNetWorthHistoryChart: View {
        let history: NativeNetWorthHistory
        let currency: Currency
        @Binding var selection: FinancialDate?
        let showList: () -> Void
        let showSnapshot: (FinancialDate) -> Void
        @State private var range: NativeNetWorthHistory.Range
        @Environment(\.amountsHidden) private var hidden

        init(
            history: NativeNetWorthHistory, currency: Currency, selection: Binding<FinancialDate?>,
            initialRange: NativeNetWorthHistory.Range = .all, showList: @escaping () -> Void,
            showSnapshot: @escaping (FinancialDate) -> Void
        ) {
            self.history = history
            self.currency = currency
            _selection = selection
            _range = State(initialValue: initialRange)
            self.showList = showList
            self.showSnapshot = showSnapshot
        }

        private var shownRows: [NativeNetWorthHistory.Row] { history.chartRows(in: range) }
        private var selectedRow: NativeNetWorthHistory.Row? {
            guard !hidden, let selection else { return nil }
            return shownRows.first { $0.date == selection && $0.isComplete }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text.shell("Net worth history").font(.headline).accessibilityAddTraits(.isHeader)
                switch history.form {
                case .line: line
                case .comparison: NativeNetWorthComparison(history: history)
                }
                if !history.rows.isEmpty { actions }
            }
            .onChange(of: hidden) { _, isHidden in
                if isHidden { selection = nil }
            }
            .onChange(of: range) { _, _ in clearUncoveredSelection() }
            .onChange(of: history) { _, _ in clearUncoveredSelection() }
        }

        @ViewBuilder private var line: some View {
            if history.offersRecentRange {
                NativeNetWorthRangeControl(range: $range)
            }
            NativeNetWorthHistoryReadout(history: history, range: range, selected: selectedRow, currency: currency)
            NativeNetWorthHistoryPlot(rows: shownRows, currency: currency, selection: $selection)
            if history.hasGap(in: range) {
                Text.shell("A missing snapshot breaks the line. No change is inferred across it.")
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private var actions: some View {
            VStack(alignment: .leading, spacing: 4) {
                if let selectedRow {
                    Button {
                        showSnapshot(selectedRow.date)
                    } label: {
                        Text.shell("Show snapshot")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.detail")
                    Button {
                        selection = nil
                    } label: {
                        Text.shell("Clear selection")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.clear")
                }
                Button {
                    showList()
                } label: {
                    Text.shell("Show as list")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.list")
            }
        }

        private func clearUncoveredSelection() {
            guard let selection, !shownRows.contains(where: { $0.date == selection && $0.isComplete }) else { return }
            self.selection = nil
        }
    }

    struct NativeNetWorthHistoryPlot: View {
        let rows: [NativeNetWorthHistory.Row]
        let currency: Currency
        @Binding var selection: FinancialDate?
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 160

        private var includesZero: Bool { rows.contains { ($0.plotted ?? 0) < 0 } }

        private var labels: NativeAmountAxisLabels {
            let axis = NativeChartGeometry.axis(values: rows.compactMap(\.plotted), includeZero: includesZero)
            return NativeAmountAxisLabels(ticks: axis.ticks, currency: currency, locale: locale)
        }

        var body: some View {
            let labels = labels
            NativeTrendLineChart(
                points: NativeNetWorthHistoryText.points(rows, locale: locale), selection: $selection,
                title: Localizer(locale: locale)("Net worth history"), showsMarks: true,
                axisDays: [rows.first?.date, rows.last?.date].compactMap { $0 },
                axisText: { labels($0) }, includeZero: includesZero
            )
            .frame(height: max(100, plotHeight))
            .accessibilityIdentifier("native.chart.netWorthHistory.plot")
        }
    }
#endif
