#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativePlanningContextCard: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            let trips = content?.value?.trips ?? []
            if let trip = trips.first(where: { !$0.isClosed }) {
                Section {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: .planning, .trip(tripID: trip.id))) {
                        NativeOverviewTripCard(trip: trip, today: ledger.financialDay(referenceDate))
                    }
                    .buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(.hidden)
                    .nativeTripZoomSource(trip.id, in: zoom)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("native.planning.trip.card")
                    if trips.count > 1 {
                        NavigationLink(value: ledger.spaceID.overviewRoute(in: .planning, .trips)) {
                            Text.shell("Trips and events")
                        }
                        .accessibilityIdentifier("native.planning.trips")
                    }
                }
            }
        }
    }
#endif
