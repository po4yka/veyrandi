#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewTripsSection: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var creating = false
        /// The ink on the tint fill; a disabled button keeps the system disabled style.
        private var enabledInk: AnyShapeStyle {
            content?.value == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(ShellTint.ink(for: palette))
        }
        /// A label on two or more lines needs a rounded rectangle; a capsule clips its corners.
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
                        NativeOverviewTripCard(trip: trip)
                    }
                    .buttonStyle(.lumenPress)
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
            .sheet(isPresented: $creating) { NativeOverviewTripEditor(original: nil) }
        }
    }

    /// The context card of a trip: one object in the deep cover color. The cover above gives the name, the dates,
    /// and the countdown or the trip day; a perforation separates the cost part below, which gives the spent
    /// amount, the plan, and the spent-of-planned track with today in the trip dates.
    struct NativeOverviewTripCard: View {
        let trip: NativeOverviewTrip
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.dynamicTypeSize) private var textSize

        private var deep: Color { NativeContextCoverColor.deep.color(palette) }
        private var pale: Color { NativeContextCoverColor.pale.color(palette) }
        /// The secondary ink on the deep color; Increase Contrast keeps the full pale ink.
        private var paleSecondary: Color { pale.opacity(contrast == .increased ? 1 : 0.78) }

        var body: some View {
            NativeOverviewTripCostView(trip: trip) { projection, loading in
                VStack(alignment: .leading, spacing: 0) {
                    NativeOverviewContextCover(trip: trip, framed: false)
                    NativeTripPerforation(color: pale.opacity(0.35))
                    details(projection, loading: loading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(pale)
                .tint(pale)
                .background(deep, in: RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous))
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
                    spentReadout(spent, estimated: projection?.isEstimated == true)
                    if let progress = progress(spent.money) {
                        LumenTripTrack(fraction: progress, today: today, ink: pale, ground: deep)
                    }
                    if projection?.isEstimated == true {
                        Text.shell("Estimate").font(.caption).foregroundStyle(paleSecondary)
                    }
                    if projection?.uncountedEventIDs.isEmpty == false {
                        Text.shell("Records dated after today or excluded from reports are not counted.")
                            .font(.caption).foregroundStyle(paleSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text.shell("Linked record costs are incomplete.")
                }
                if !hidden {
                    LabeledContent {
                        Text(trip.linkedEventIDs.count, format: .number).monospacedDigit()
                            .foregroundStyle(pale)
                    } label: {
                        Text.shell("Linked records").foregroundStyle(paleSecondary)
                    }
                    .font(.caption)
                }
            }
            .padding(16)
        }

        /// The spent figure in the Lumen figure style on the cover color, then the plan. At an accessibility text
        /// size the large figure would take most of the screen, so one sentence gives both amounts. VoiceOver reads
        /// the spoken amounts in one sentence.
        private func spentReadout(_ spent: QuantizedMoney, estimated: Bool) -> some View {
            let approximate = estimated || spent.quantization.wasRounded
            let localizer = Localizer(locale: locale)
            let planned = localizer.money(trip.definition.budget)
            let spokenSpent = OverviewPresentation.spoken(spent.money, estimated: approximate, locale: locale)
            let spokenPlanned = OverviewPresentation.spoken(trip.definition.budget, estimated: false, locale: locale)
            return VStack(alignment: .leading, spacing: 2) {
                if textSize.isAccessibilitySize {
                    let shown = (approximate ? "≈\u{00A0}" : "") + localizer.money(spent.money)
                    Text.shell("\(shown) spent of \(planned) planned")
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    LumenTripFigure(money: spent.money, estimated: approximate, ink: pale, minorInk: paleSecondary)
                    Text.shell("spent of \(planned) planned").font(.subheadline).foregroundStyle(paleSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("\(spokenSpent) spent of \(spokenPlanned) planned"))
        }

        /// The passed part of the trip dates during the trip; the date fraction is geometry only.
        private var today: Double? {
            guard
                case .inProgress(let day, let count) = NativeOverviewContextCover.phase(
                    trip.definition.dates, today: NativeFinancialDay.from(referenceDate ?? Date())),
                count > 0
            else { return nil }
            // The tick stands in the middle of today.
            return (Double(day) - 0.5) / Double(count)
        }

        private func progress(_ spent: Money) -> Double? {
            guard trip.definition.budget.isPositive,
                let share = try? ExactRational(spent.amount).divided(by: ExactRational(trip.definition.budget.amount)),
                let value = try? share.quantized(using: .init(scale: 6))
            else { return nil }
            return min(1, max(0, NSDecimalNumber(decimal: value.value.decimalValue).doubleValue))
        }
    }

    /// The perforation of a ticket between the cover and the cost part of the trip card. It is decorative.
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
            List {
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
            .sheet(isPresented: $creating) { NativeOverviewTripEditor(original: nil) }
        }
    }
#endif
