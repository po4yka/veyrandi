#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewReadoutPart: View {
        let label: LocalizedStringKey
        let money: Money?
        let estimated: Bool
        var positive = false
        var time: (shown: String, spoken: String)?
        @Environment(\.locale) var locale
        @Environment(\.nativePalette) var palette
        @Environment(\.dynamicTypeSize) var textSize

        private var color: Color { positive ? OverviewColors(palette: palette).positive : .primary }
        var body: some View {
            Group {
                if textSize.isAccessibilitySize {
                    vertical
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            name.fixedSize(horizontal: true, vertical: true)
                            value.fixedSize(horizontal: true, vertical: true)
                        }
                        vertical
                    }
                }
            }
            .font(Font.allo(.subheadline))
            .accessibilityElement(children: .combine)
        }

        private var name: some View {
            HStack(spacing: 6) {
                if positive { Circle().fill(color).frame(width: 7, height: 7).accessibilityHidden(true) }
                Text.shell(label)
            }
            .foregroundStyle(color)
        }

        var vertical: some View {
            VStack(alignment: .leading, spacing: 4) {
                name
                value.fittedFigure()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        var value: some View {
            Group {
                if let time = marked {
                    Text(verbatim: time.shown)
                } else if let money {
                    Text(verbatim: (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money))
                } else {
                    Text.shell("Unavailable")
                }
            }
            .monospacedDigit().lineLimit(1).foregroundStyle(color)
            .accessibilityLabel(Text(verbatim: spoken))
        }

        private var marked: (shown: String, spoken: String)? {
            time
        }

        private var spoken: String {
            if let time = marked { return time.spoken }
            guard let money else { return Localizer(locale: locale)("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }
    }

    struct NativeOverviewScrubReserve: View {
        let snapshot: NativeOverviewSnapshot

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                let categories = NativeOverviewProjection.chartCategoriesIfAvailable(snapshot.categories) ?? []
                if !categories.isEmpty { NativeOverviewDayLegend(categories: categories, times: nil) }
                if snapshot.days.contains(where: { $0.income.value.isPositive }) {
                    NativeOverviewReadoutPart(
                        label: "Income", money: OverviewPresentation.money(snapshot.report.value?.totals.income),
                        estimated: snapshot.incomeEstimated, positive: true)
                }
            }
        }
    }
#endif
