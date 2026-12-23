#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewTripCard: View {
        let trip: NativeOverviewTrip
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Figures private var figures
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            NativeOverviewTripCostView(trip: trip) { projection, loading in
                VStack(alignment: .leading, spacing: 0) {
                    NativeOverviewContextCover(trip: trip, today: today, framed: false)
                    NativeTripPerforation(color: Color.primary.opacity(contrast == .increased ? 0.5 : 0.22))
                    details(projection, loading: loading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.primary)
                .lumenTripGround(hue: NativeContextCoverColor.mid.color(palette))
                .contentShape(RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }

        private func details(_ projection: NativeOverviewTripProjection?, loading: Bool) -> some View {
            VStack(alignment: .leading, spacing: 10) {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if loading {
                    ProgressView().frame(maxWidth: .infinity, alignment: .leading)
                } else if let spent = projection?.spent {
                    let approximate = projection?.isEstimated == true || spent.quantization.wasRounded
                    let time = figures.trip(trip, projection, today: today, estimated: approximate)
                    let share = share(spent.money, time: time, scale: 6)
                    if let day = projection?.day {
                        NativeTripDayLead(
                            day: day, today: today, ends: trip.definition.dates.end, estimated: approximate)
                    }
                    spentReadout(
                        spent, approximate: approximate,
                        share: self.share(spent.money, time: time, scale: 2)
                            .map { ($0, over: share.map { $0 > 1 } ?? false) },
                        time: time, leads: projection?.day == nil)
                    if let share {
                        LumenTripTrack(fraction: Self.fraction(share), today: progress, over: share > 1)
                    }
                    if projection?.isEstimated == true {
                        Text.shell("Estimate").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                    if projection?.uncountedEventIDs.isEmpty == false {
                        Text.shell("Records dated after today or excluded from reports are not counted.")
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text.shell("Linked record costs are incomplete.")
                }
                if !hidden {
                    LabeledContent {
                        Text(trip.linkedEventIDs.count, format: .number).monospacedDigit()
                            .foregroundStyle(.primary)
                    } label: {
                        Text.shell("Linked records").foregroundStyle(Lumen.secondaryInk)
                    }
                    .font(Font.allo(.footnote))
                }
            }
            .padding(16)
        }

        private func spentReadout(
            _ spent: QuantizedMoney, approximate: Bool, share: (value: Decimal, over: Bool)?,
            time: (limit: FigureTime, spent: FigureTime, left: FigureTime)?, leads: Bool
        ) -> some View {
            let localizer = Localizer(locale: locale)
            let spentTime = time?.spent.text
            let plannedTime = time?.limit.text
            let planned = plannedTime?.shown ?? localizer.money(trip.definition.budget)
            let spokenSpent =
                spentTime?.spoken ?? OverviewPresentation.spoken(spent.money, estimated: approximate, locale: locale)
            let spokenPlanned =
                plannedTime?.spoken
                ?? OverviewPresentation.spoken(trip.definition.budget, estimated: false, locale: locale)
            return VStack(alignment: .leading, spacing: 2) {
                if textSize.isAccessibilitySize || !leads {
                    let shown = spentTime?.shown ?? (approximate ? "≈\u{00A0}" : "") + localizer.money(spent.money)
                    Text.shell("\(shown) spent of \(planned) planned")
                        .font(leads ? nil : Font.allo(.subheadline))
                        .foregroundStyle(!leads && share?.over == true ? Lumen.overspend : Color.primary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        if let spentTime {
                            Text(verbatim: spentTime.shown)
                                .font(Lumen.figureFont(28, weight: .semibold, relativeTo: .title2))
                                .foregroundStyle(.primary)
                        } else {
                            LumenTripFigure(
                                money: spent.money, estimated: approximate, ink: .primary, minorInk: Lumen.secondaryInk)
                        }
                        Spacer(minLength: 0)
                        if let share, share.value >= 0 {
                            Text(verbatim: percent(share.value, approximate: approximate))
                                .font(Lumen.figureFont(17, weight: .medium, relativeTo: .body))
                                .foregroundStyle(share.over ? Lumen.overspend : Lumen.secondaryInk)
                                .lineLimit(1).fixedSize()
                        }
                    }
                    Text.shell("spent of \(planned) planned").font(Font.allo(.subheadline)).foregroundStyle(
                        Lumen.secondaryInk
                    )
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("\(spokenSpent) spent of \(spokenPlanned) planned"))
        }

        private var progress: Double? {
            guard
                case .inProgress(let day, let count) = NativeOverviewContextCover.phase(
                    trip.definition.dates, today: today),
                count > 0
            else { return nil }
            return (Double(day) - 0.5) / Double(count)
        }

        private func share(
            _ spent: Money, time: (limit: FigureTime, spent: FigureTime, left: FigureTime)?,
            scale: Int
        ) -> Decimal? {
            if let time {
                guard time.limit.hours.isPositive else { return nil }
                do {
                    return try time.spent.hours.divided(by: time.limit.hours)
                        .quantized(using: .init(scale: scale)).value.decimalValue
                } catch {
                    NativeFailureLog.record("trip time share", error)
                    return nil
                }
            }
            guard trip.definition.budget.isPositive,
                let value = spent.amount.shareIfAvailable(of: trip.definition.budget.amount, scale: scale)
            else { return nil }
            return value.decimalValue
        }

        private static func fraction(_ share: Decimal) -> Double {
            NativeChartValue.unit(share)
        }

        private func percent(_ share: Decimal, approximate: Bool) -> String {
            let value = share.formatted(.percent.locale(locale).precision(.fractionLength(0)))
                .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
            return approximate ? "≈\u{00A0}" + value : value
        }
    }

    private struct NativeTripPerforation: View {
        let color: Color

        var body: some View {
            Line()
                .stroke(color, style: .init(lineWidth: 1.5, lineCap: .round, dash: [0.5, 6]))
                .frame(height: 1.5)
                .padding(.horizontal, 16)
                .accessibilityHidden(true)
        }

        private struct Line: Shape {
            func path(in rect: CGRect) -> Path {
                Path {
                    $0.move(to: CGPoint(x: rect.minX, y: rect.midY))
                    $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
                }
            }
        }
    }

    struct NativeOverviewDateRange: View {
        let period: FinancialDateRange
        var body: some View {
            if let start = NativeFinancialDay.display(period.start), let end = NativeFinancialDay.display(period.end) {
                Text(start..<end, format: .interval.day().month().year())
            }
        }
    }

    extension FigureRenderer {
        func trip(
            _ trip: NativeOverviewTrip, _ projection: NativeOverviewTripProjection?, today: FinancialDate?,
            estimated: Bool
        ) -> (limit: FigureTime, spent: FigureTime, left: FigureTime)? {
            let budget = trip.definition.budget
            guard let life = projection?.life, life.expenseComplete,
                let spent = projection?.spent?.money, let money = budget.subtractingIfAvailable(spent), let today
            else { return nil }
            let day = min(today, trip.definition.dates.end)
            guard
                let values = block({ basis in
                    let hours = basis.flow(life.parts).expense
                    let limit = basis.hours(budget, on: day)
                    return FigureBlock(
                        entries: [
                            FigureEntry(hours: limit, money: ExactRational(budget.amount), as: .cost, estimated: false),
                            FigureEntry(
                                hours: hours, money: ExactRational(spent.amount), as: .level, estimated: estimated),
                            FigureEntry(
                                hours: NativeLifeTime.difference(limit, hours), money: ExactRational(money.amount),
                                as: .cost, estimated: estimated),
                        ])
                })
            else { return nil }
            return (values[0], values[1], values[2])
        }
    }
#endif
