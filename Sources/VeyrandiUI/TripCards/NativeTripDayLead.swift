#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTripDayLead: View {
        let day: NativeTripDay
        let today: FinancialDate?
        let ends: FinancialDate
        let estimated: Bool
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("Available today").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                if let time = figures.text(day.available, on: today, as: .cost, estimated: estimated) {
                    Text(verbatim: time.shown)
                        .font(Lumen.figureFont(28, weight: .semibold, relativeTo: .title2))
                        .accessibilityLabel(Text(verbatim: time.spoken))
                } else {
                    LumenTripFigure(
                        money: day.available, estimated: estimated, ink: .primary, minorInk: Lumen.secondaryInk
                    )
                    .accessibilityLabel(
                        Text(
                            verbatim: OverviewPresentation.spoken(day.available, estimated: estimated, locale: locale)))
                }
                if let over = day.over {
                    let amount = figures.tripAmount(over, on: today, estimated: estimated)
                    Text.shell("Over today by \(amount.shown)").foregroundStyle(Lumen.overspend)
                        .accessibilityLabel(Text.shell("Over today by \(amount.spoken)"))
                        .accessibilityIdentifier("native.overview.trip.today.over")
                }
                if let later = day.later, let last = NativeFinancialDay.display(ends) {
                    let amount = figures.tripAmount(later, on: today, estimated: estimated)
                    let end = last.formatted(.dateTime.day().month(.wide).shown(in: locale))
                    Text.shell("Then \(amount.shown) a day until \(end)").foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text.shell("Then \(amount.spoken) a day until \(end)"))
                }
            }
            .font(Font.allo(.subheadline))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.overview.trip.today")
        }
    }

    extension FigureRenderer {
        func tripAmount(_ money: Money, on day: FinancialDate?, estimated: Bool) -> (shown: String, spoken: String) {
            text(money, on: day, as: .cost, estimated: estimated)
                ?? (
                    (estimated ? "≈\u{00A0}" : "") + localizer.money(money),
                    OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
                )
        }
    }
#endif
