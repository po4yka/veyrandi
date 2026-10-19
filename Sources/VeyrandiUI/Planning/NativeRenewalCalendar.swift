#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The renewal calendar (DESIGN.md section 5, owner decision of 2026-10-11): 12 month tiles with the month, its
    /// whole amount, and a dot for each charge. A larger dot marks a charge of at least 60 percent of the largest
    /// planned charge; a bold amount marks a month more than 15 percent above the average month. A tile is a button
    /// that selects its month in the plan. The grid has four columns, and three at accessibility text sizes.
    struct NativeRenewalCalendar: View {
        let calendar: NativeSubscriptionCalendar
        let selected: String?
        let select: (String) -> Void
        @Environment(\.dynamicTypeSize) private var textSize

        private var columns: [GridItem] {
            Array(repeating: GridItem(.flexible(), spacing: 8), count: textSize.isAccessibilitySize ? 3 : 4)
        }

        var body: some View {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(calendar.tiles) { tile in
                    NativeRenewalCalendarTile(tile: tile, isSelected: tile.id == selected) { select(tile.id) }
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text.shell("Renewal calendar"))
            .accessibilityIdentifier("native.chart.renewalCalendar")
        }
    }

    /// One month tile. The amount is the whole amount of the tile; the label speaks the exact planned amount.
    private struct NativeRenewalCalendarTile: View {
        let tile: NativeSubscriptionCalendarTile
        let isSelected: Bool
        let action: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        /// The two dot sizes in points: the regular dot is the chart mark size.
        private static let largeDot: CGFloat = 9
        private static let selectedOutline: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }
        private var text: NativeSubscriptionCostText { .init(locale: locale) }

        var body: some View {
            Button(action: action) {
                VStack(spacing: 4) {
                    Text(verbatim: text.monthMark(tile)).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    Text(verbatim: text.wholeAmount(tile)).font(.subheadline).fontWeight(tile.isBold ? .bold : .regular)
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    dots
                }
                .frame(maxWidth: .infinity, minHeight: 64)
                .padding(.vertical, 8)
                .background(
                    colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(colors.ink, lineWidth: Self.selectedOutline)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: text.tileLabel(tile)))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.chart.renewalCalendar.tile.\(tile.id)")
        }

        /// A dot for each charge; the dots wrap and stay centered under the amount.
        private var dots: some View {
            NativeDotRows(spacing: 3) {
                ForEach(tile.dots) { dot in
                    Circle().fill(colors.ink)
                        .frame(
                            width: dot.isLarge ? Self.largeDot : NativeChartStyle.markDiameter,
                            height: dot.isLarge ? Self.largeDot : NativeChartStyle.markDiameter)
                }
            }
            .frame(minHeight: NativeChartStyle.markDiameter)
            .accessibilityHidden(true)
        }
    }

    /// Rows of dots that wrap at the width of the tile and center each row.
    private struct NativeDotRows: Layout {
        var spacing: CGFloat

        private struct Row {
            var indices: [Int] = []
            var width: CGFloat = 0
            var height: CGFloat = 0
        }

        private func rows(in width: CGFloat, subviews: Subviews) -> [Row] {
            var rows: [Row] = []
            var current = Row()
            for index in subviews.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
                if needed > width, !current.indices.isEmpty {
                    rows.append(current)
                    current = Row()
                }
                current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
                current.height = max(current.height, size.height)
                current.indices.append(index)
            }
            if !current.indices.isEmpty { rows.append(current) }
            return rows
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let rows = rows(in: proposal.width ?? .infinity, subviews: subviews)
            let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
            return CGSize(width: rows.map(\.width).max() ?? 0, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            var top = bounds.minY
            for row in rows(in: bounds.width, subviews: subviews) {
                var left = bounds.minX + (bounds.width - row.width) / 2
                for index in row.indices {
                    let size = subviews[index].sizeThatFits(.unspecified)
                    subviews[index].place(
                        at: CGPoint(x: left, y: top + (row.height - size.height) / 2), proposal: .unspecified)
                    left += size.width + spacing
                }
                top += row.height + spacing
            }
        }
    }
#endif
