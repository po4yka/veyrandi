import MapKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPlacesMap: View {
    let places: [NativePlaceRow]
    let currency: VeyrandiCore.Currency
    let showRecords: MacShowRecords
    @State private var showing = false
    @State private var position = MapCameraPosition.automatic
    @State private var selection: NativePlaceRow.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    showing.toggle()
                    reset()
                } label: {
                    Label(showing ? LocalizedStringKey("Hide map") : "Show map", systemImage: "map")
                }.accessibilityIdentifier("placesMap")
                if showing {
                    Button("Fit all places") { reset() }
                } else {
                    Text("Apple Maps receives the map area.").font(Font.allo(.footnote)).foregroundStyle(.secondary)
                }
            }
            if showing {
                Map(position: $position, selection: $selection) {
                    ForEach(places) { place in
                        Marker(
                            place.name,
                            coordinate: CLLocationCoordinate2D(
                                latitude: place.location.latitude, longitude: place.location.longitude)
                        ).tag(place.id)
                    }
                }
                .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
                .mapControls {
                    MapCompass()
                    MapZoomStepper()
                }
                .frame(height: 320)
                .accessibilityLabel("Spending by place")
                if let place = places.first(where: { $0.id == selection }) {
                    detail(place)
                }
                Divider()
            }
        }.onChange(of: places) { reset() }
    }

    private func detail(_ place: NativePlaceRow) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: place.name).fontWeight(.medium)
                if let address = place.address { Text(verbatim: address).foregroundStyle(.secondary) }
                if let category = place.category { Text(verbatim: category.name) }
            }
            Spacer()
            LumenMoneyText(
                money: place.total?.quantizedMoney?.money, currency: currency,
                size: .row, estimated: place.isEstimated)
            Button("Show transactions") { showRecords(place.events, name: Text(verbatim: place.name)) }
        }
    }

    private func reset() {
        selection = nil
        position = .automatic
    }
}
