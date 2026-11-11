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
        @State private var creating = false

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trips)) {
                    HStack {
                        Text.shell("Trips and events").font(.title2.bold())
                        Image(systemName: "chevron.forward").font(.caption).accessibilityHidden(true)
                    }
                    .foregroundStyle(.primary)
                }
                .accessibilityIdentifier("native.overview.trips.open")
                if let trip = content?.value?.trips.first(where: { !$0.isClosed }) {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trip(tripID: trip.id))) {
                        NativeOverviewTripCard(trip: trip)
                    }
                    .buttonStyle(.plain)
                    .nativeTripZoomSource(trip.id, in: zoom)
                    .accessibilityIdentifier("native.overview.trip.card")
                } else {
                    Text.shell(
                        content?.value?.trips.isEmpty == false ? "No active trips or events" : "No trips or events yet"
                    )
                    .foregroundStyle(OverviewColors.secondaryLabel)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("New trip or event")
                    }
                    .buttonStyle(.actionCapsule).disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.trip.new").nativeWriteControl()
                }
            }
            .sheet(isPresented: $creating) { NativeOverviewTripEditor(original: nil) }
        }
    }

    struct NativeOverviewTripCard: View {
        let trip: NativeOverviewTrip
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            NativeOverviewTripCostView(trip: trip) { projection, loading in
                VStack(alignment: .leading, spacing: 16) {
                    NativeOverviewContextCover(trip: trip)
                    details(projection, loading: loading)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quinary, in: RoundedRectangle(cornerRadius: 26))
                .accessibilityElement(children: .combine)
            }
        }

        private func details(_ projection: NativeOverviewTripProjection?, loading: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if loading {
                    ProgressView().frame(maxWidth: .infinity, alignment: .leading)
                } else if let spent = projection?.spent {
                    let planned = Localizer(locale: locale).money(trip.definition.budget)
                    Text.shell(
                        "\(actualText(spent, estimated: projection?.isEstimated == true)) spent of \(planned) planned")
                    if projection?.isEstimated == true { Text.shell("Estimate").font(.caption) }
                    if projection?.uncountedEventIDs.isEmpty == false {
                        Text.shell("Records dated after today or excluded from reports are not counted.").font(.caption)
                    }
                    if let progress = progress(spent.money) { ProgressView(value: progress).accessibilityHidden(true) }
                } else {
                    Text.shell("Linked record costs are incomplete.")
                }
                if !hidden {
                    LabeledContent {
                        Text(trip.linkedEventIDs.count, format: .number)
                    } label: {
                        Text.shell("Linked records")
                    }
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .padding(.horizontal, 8).padding(.bottom, 8)
        }

        private func progress(_ spent: Money) -> Double? {
            guard trip.definition.budget.isPositive,
                let share = try? ExactRational(spent.amount).divided(by: ExactRational(trip.definition.budget.amount)),
                let value = try? share.quantized(using: .init(scale: 6))
            else { return nil }
            return min(1, max(0, NSDecimalNumber(decimal: value.value.decimalValue).doubleValue))
        }

        private func actualText(_ spent: QuantizedMoney, estimated: Bool) -> String {
            ((estimated || spent.quantization.wasRounded) ? "≈\u{00A0}" : "")
                + Localizer(locale: locale).money(spent.money)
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
