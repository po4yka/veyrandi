#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeGoalRowLabel: View {
        let name: String
        let figure: NativeGoalRowFigure?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            if let figure, !hidden {
                VStack(alignment: .leading, spacing: 8) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(verbatim: name).fixedSize()
                            Spacer(minLength: 8)
                            if let percent = percent(figure) { Text(verbatim: percent).monospacedDigit().fixedSize() }
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: name)
                            if let percent = percent(figure) { Text(verbatim: percent).monospacedDigit() }
                        }
                    }
                    if figure.percent != nil { bar(figure) }
                    Text(verbatim: Self.amounts(figure, locale: locale))
                        .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(figure)))
            } else {
                Text(verbatim: name)
            }
        }

        private func spoken(_ figure: NativeGoalRowFigure) -> String {
            let amounts = Self.amounts(figure, locale: locale, spoken: true)
            return ([name, percent(figure)].compactMap { $0 } + [amounts]).joined(separator: ", ")
        }

        private func percent(_ figure: NativeGoalRowFigure) -> String? {
            let mark = figure.isEstimated ? "≈\u{00A0}" : ""
            return figure.percent.map { mark + OverviewPresentation.percentage($0, locale: locale, compact: true) }
        }

        private func bar(_ figure: NativeGoalRowFigure) -> some View {
            let colors = OverviewColors(palette: palette)
            let share = min(max(figure.percent.map(NativeChartValue.fraction(percent:)) ?? 0, 0), 1)
            return GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                    if share > 0 {
                        Capsule().fill(Lumen.tint(palette))
                            .frame(width: max(NativeBudgetBar.height, geometry.size.width * share))
                    }
                }
            }
            .frame(height: NativeBudgetBar.height)
            .accessibilityHidden(true)
        }

        static func amounts(_ figure: NativeGoalRowFigure, locale: Locale, spoken: Bool = false) -> String {
            let localizer = Localizer(locale: locale)
            let target =
                spoken
                ? OverviewPresentation.spoken(figure.target, estimated: false, locale: locale)
                : localizer.money(figure.target)
            guard let money = figure.saved else { return localizer("Target \(target)") }
            let saved =
                spoken
                ? OverviewPresentation.spoken(money, estimated: figure.isEstimated, locale: locale)
                : (figure.isEstimated ? "≈\u{00A0}" : "") + localizer.money(money)
            return localizer("\(saved) of \(target)")
        }
    }
#endif
