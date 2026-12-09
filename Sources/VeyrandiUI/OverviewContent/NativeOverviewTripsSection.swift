#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewTripsSection: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var creating = false
        private var enabledInk: AnyShapeStyle {
            content?.value == nil ? AnyShapeStyle(Lumen.secondaryInk) : AnyShapeStyle(ShellTint.ink(for: palette))
        }
        private var buttonShape: ButtonBorderShape {
            textSize.isAccessibilitySize ? .roundedRectangle(radius: Lumen.innerRadius) : .capsule
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trips)) {
                    OverviewSectionTitle(key: "Trips and events")
                }
                .accessibilityIdentifier("native.overview.trips.open")
                if let trip = content?.value?.trips.first(where: { !$0.isClosed }) {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trip(tripID: trip.id))) {
                        NativeOverviewTripCard(trip: trip, today: ledger.financialDay(referenceDate))
                    }
                    .buttonStyle(.lumenTripPress)
                    .nativeTripZoomSource(trip.id, in: zoom)
                    .accessibilityIdentifier("native.overview.trip.card")
                } else {
                    Text.shell(
                        content?.value?.trips.isEmpty == false ? "No active trips or events" : "No trips or events yet"
                    )
                    .foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("New trip or event").foregroundStyle(enabledInk)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(buttonShape)
                    .disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.trip.new").nativeWriteControl()
                }
            }
            .sheet(isPresented: $creating) { NativeOverviewTripEditor(original: nil, now: ledger.now()) }
        }
    }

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
                    let time = figures.trip(trip, projection, today: today)
                    let share = share(spent.money, time: time, scale: 6)
                    spentReadout(
                        spent, estimated: projection?.isEstimated == true,
                        share: self.share(spent.money, time: time, scale: 2), over: share.map { $0 > 1 } ?? false,
                        time: time)
                    if let share {
                        LumenTripTrack(fraction: Self.fraction(share), today: progress, over: share > 1)
                    }
                    if projection?.isEstimated == true {
                        Text.shell("Estimate").font(.caption).foregroundStyle(Lumen.secondaryInk)
                    }
                    if projection?.uncountedEventIDs.isEmpty == false {
                        Text.shell("Records dated after today or excluded from reports are not counted.")
                            .font(.caption).foregroundStyle(Lumen.secondaryInk)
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
                    .font(.caption)
                }
            }
            .padding(16)
        }

        private func spentReadout(
            _ spent: QuantizedMoney, estimated: Bool, share: Decimal?, over: Bool,
            time: (limit: ExactRational, spent: ExactRational)?
        ) -> some View {
            let approximate = estimated || spent.quantization.wasRounded
            let localizer = Localizer(locale: locale)
            let spentTime = time.flatMap {
                figures.text(
                    FigureEntry(
                        hours: $0.spent, money: ExactRational(spent.money.amount), as: .level, estimated: approximate))
            }
            let plannedTime = time.flatMap {
                figures.text(
                    FigureEntry(hours: $0.limit, money: ExactRational(trip.definition.budget.amount), as: .cost))
            }
            let planned = plannedTime?.shown ?? localizer.money(trip.definition.budget)
            let spokenSpent =
                spentTime?.spoken ?? OverviewPresentation.spoken(spent.money, estimated: approximate, locale: locale)
            let spokenPlanned =
                plannedTime?.spoken
                ?? OverviewPresentation.spoken(trip.definition.budget, estimated: false, locale: locale)
            return VStack(alignment: .leading, spacing: 2) {
                if textSize.isAccessibilitySize {
                    let shown = spentTime?.shown ?? (approximate ? "≈\u{00A0}" : "") + localizer.money(spent.money)
                    Text.shell("\(shown) spent of \(planned) planned")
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
                        if let share, share >= 0 {
                            Text(verbatim: percent(share, approximate: approximate))
                                .font(Lumen.figureFont(17, weight: .medium, relativeTo: .body))
                                .foregroundStyle(over ? Lumen.overspend : Lumen.secondaryInk)
                                .lineLimit(1).fixedSize()
                        }
                    }
                    Text.shell("spent of \(planned) planned").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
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
            _ spent: Money, time: (limit: ExactRational, spent: ExactRational)?, scale: Int
        ) -> Decimal? {
            if let time {
                guard time.limit.isPositive else { return nil }
                do {
                    return try time.spent.divided(by: time.limit).quantized(using: .init(scale: scale)).value
                        .decimalValue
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

    struct NativeOverviewTripsList: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @State private var creating = false
        var body: some View {
            LumenList {
                ForEach(content?.value?.trips ?? []) { trip in
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trip(tripID: trip.id))) {
                        VStack(alignment: .leading) {
                            if hidden { Text.shell("Trip or event") } else { Text(verbatim: trip.definition.name) }
                            NativeOverviewDateRange(period: trip.definition.dates).font(.caption).foregroundStyle(
                                OverviewColors.secondaryLabel)
                            if trip.isClosed { Text.shell("Closed").font(.caption) }
                        }
                    }
                }
                Button {
                    creating = true
                } label: {
                    Text.shell("New trip or event")
                }
                .disabled(content?.value == nil)
                .accessibilityIdentifier("native.overview.trip.new").nativeWriteControl()
            }
            .navigationTitle(Text.shell("Trips and events"))
            .sheet(isPresented: $creating) { NativeOverviewTripEditor(original: nil, now: ledger.now()) }
        }
    }

    extension FigureRenderer {
        func trip(
            _ trip: NativeOverviewTrip, _ projection: NativeOverviewTripProjection?, today: FinancialDate?
        ) -> (limit: ExactRational, spent: ExactRational)? {
            let budget = trip.definition.budget
            guard let basis, let life = projection?.life, life.expenseComplete,
                let spent = projection?.spent?.money, let money = budget.subtractingIfAvailable(spent), let today
            else { return nil }
            let day = min(today, trip.definition.dates.end)
            let hours = basis.flow(life.parts).expense
            let left = NativeLifeTime.difference(basis.value(of: budget, on: day)?.hours, hours)
            guard
                let values = values(
                    [
                        FigureEntry(budget, on: day, as: .cost),
                        FigureEntry(hours: hours, money: ExactRational(spent.amount), as: .level),
                    ], states: [FigureState(time: left, money: ExactRational(money.amount))])
            else { return nil }
            return (values[0].hours, values[1].hours)
        }
    }
#endif
