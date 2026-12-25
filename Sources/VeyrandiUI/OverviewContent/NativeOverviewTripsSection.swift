#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
#endif
