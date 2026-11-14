#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The context card of the current or next trip, below Upcoming (DESIGN.md section 8). Planning shows it only
    /// when an open trip exists; Overview keeps the route to start one.
    struct NativePlanningContextCard: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let trip = content?.value?.trips.first(where: { !$0.isClosed }) {
                Section {
                    NavigationLink(value: ledger.spaceID.overviewRoute(.trip(tripID: trip.id))) {
                        NativeOverviewTripCard(trip: trip)
                    }
                    .buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(.hidden)
                    .nativeTripZoomSource(trip.id, in: zoom)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("native.planning.trip.card")
                }
            }
        }
    }
#endif
