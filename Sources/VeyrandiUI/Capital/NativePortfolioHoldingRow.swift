#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePortfolioHoldingRow: View {
        let line: NativePortfolioReview.Line
        let rank: Int
        let estimated: Bool
        let selected: Bool
        let hasTargets: Bool
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            return HStack(alignment: .firstTextBaseline, spacing: 12) {
                if !hidden {
                    RoundedRectangle(cornerRadius: Lumen.barRadius, style: .continuous)
                        .fill(OverviewColors(palette: palette).ink.opacity(NativeAllocationShare.strength(rank)))
                        .frame(width: 12, height: 12).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    layout {
                        Text(verbatim: NativeNameMask.name(line.name, hidden: hidden))
                            .fontWeight(selected ? .medium : .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        OverviewAmount(money: line.value, estimated: estimated)
                    }
                    if !hidden {
                        layout {
                            weights.frame(maxWidth: .infinity, alignment: .leading)
                            if let adjustment = line.adjustment, !adjustment.isZero {
                                let parts =
                                    textSize.isAccessibilitySize
                                    ? layout : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 4))
                                parts {
                                    LumenWords("Adjustment")
                                    OverviewAmount(money: adjustment, signed: true, estimated: true).fittedFigure()
                                }
                            }
                        }
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var weights: some View {
            let text = Localizer(locale: locale)
            let current = line.currentWeight.map { NativePortfolioText.percent($0, locale: locale) }
            let target = line.target.map { NativePortfolioText.percent($0, locale: locale) }
            return HStack(spacing: 4) {
                Text(verbatim: current ?? "—")
                if hasTargets {
                    Image(systemName: "arrow.forward").imageScale(.small)
                    Text(verbatim: target ?? "—")
                }
            }
            .monospacedDigit()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(
                    verbatim: ([text("Current"), current ?? text("Unavailable")]
                        + (hasTargets ? [text("Target"), target ?? text("Unavailable")] : []))
                        .joined(separator: " ")))
        }
    }
#endif
