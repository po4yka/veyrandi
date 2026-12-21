#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCapitalBalanceBar: View {
        let shares: NativeCapitalBalanceShares?
        var isIncomplete = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        private static let height: CGFloat = 12
        private static let radius: CGFloat = 6

        private var colors: OverviewColors { .init(palette: palette) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        private func widths(in width: CGFloat) -> (net: Double, liabilities: Double) {
            guard !hidden, let shares else { return (0, 0) }
            return NativeBalanceBarGeometry.widths(
                netWeight: shares.netWorthWeight, liabilitiesWeight: shares.liabilitiesWeight, width: Double(width),
                gap: Double(NativeChartStyle.segmentGap), cap: Double(Self.radius))
        }

        private var keyed: (net: Bool, liabilities: Bool) {
            guard !hidden, let shares else { return (false, false) }
            return (shares.netWorthWeight > 0, shares.liabilitiesWeight > 0)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                bar
                key
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: shares)
            .accessibilityHidden(true)
        }

        private var bar: some View {
            GeometryReader { geometry in
                let parts = widths(in: geometry.size.width)
                ZStack(alignment: .leading) {
                    if isIncomplete, !hidden {
                        Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                    } else {
                        Capsule().fill(track)
                    }
                    HStack(spacing: NativeChartStyle.segmentGap) {
                        if parts.net > 0 {
                            netSegment(rounded: parts.liabilities > 0 ? .leading : .both)
                                .frame(width: parts.net)
                        }
                        if parts.liabilities > 0 {
                            liabilitiesSegment(rounded: parts.net > 0 ? .trailing : .both)
                                .frame(width: parts.liabilities)
                        }
                    }
                }
            }
            .frame(height: Self.height)
            .clipShape(Capsule())
        }

        private func netSegment(rounded: Corners) -> some View {
            rounded.shape(radius: Self.radius).fill(colors.ink)
        }

        private func liabilitiesSegment(rounded: Corners) -> some View {
            rounded.shape(radius: Self.radius).strokeBorder(OverviewColors.secondaryLabel, lineWidth: 1.5)
        }

        @ViewBuilder private var key: some View {
            let parts = keyed
            if parts.net || parts.liabilities {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) { keyEntries(parts) }
                } else {
                    HStack(spacing: 14) { keyEntries(parts) }
                }
            }
        }

        @ViewBuilder private func keyEntries(_ parts: (net: Bool, liabilities: Bool)) -> some View {
            if parts.net {
                keyEntry(swatch: RoundedRectangle(cornerRadius: 2).fill(colors.ink), key: "Net worth")
            }
            if parts.liabilities {
                keyEntry(
                    swatch: RoundedRectangle(cornerRadius: 2)
                        .strokeBorder(OverviewColors.secondaryLabel, lineWidth: 1.5),
                    key: "Liabilities")
            }
        }

        private func keyEntry<Swatch: View>(swatch: Swatch, key: LocalizedStringKey) -> some View {
            HStack(spacing: 5) {
                swatch.frame(width: 14, height: 8)
                Text.shell(key).font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    private enum Corners {
        case leading, trailing, both

        func shape(radius: CGFloat) -> UnevenRoundedRectangle {
            let start = self == .trailing ? 0 : radius
            let end = self == .leading ? 0 : radius
            return UnevenRoundedRectangle(
                topLeadingRadius: start, bottomLeadingRadius: start, bottomTrailingRadius: end, topTrailingRadius: end)
        }
    }
#endif
