# SwiftUI map patterns

Each snippet typechecks for the `arm64-apple-ios26.0-simulator` and
`arm64-apple-ios27.0-simulator` targets with the Xcode 27.0 SDK and the project
Swift settings (Swift 6 mode, warnings as errors, upcoming features). `PlacePin` is a synthetic view model for the examples, not
a project type. Map the real view state from Core reports at the adapter boundary.

## Places map

```swift
struct PlacesMap: View {
    let pins: [PlacePin]
    let showsUserLocation: Bool
    @Binding var selection: UUID?
    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $position, selection: $selection) {
            ForEach(pins) { pin in
                Annotation(pin.name, coordinate: pin.coordinate, anchor: .bottom) {
                    VStack(spacing: 2) {
                        Image(pin.glyph)
                        Text(pin.totalText).font(.caption2).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(pin.spokenSummary))
                }
                .tag(pin.id)
                .annotationTitles(.hidden)
            }
            if showsUserLocation {
                UserAnnotation()
            }
        }
        .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            if showsUserLocation {
                MapUserLocationButton()
            }
        }
        .safeAreaInset(edge: .bottom) {
            Text("Place card").frame(maxWidth: .infinity).padding()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            _ = context.region
        }
    }
}
```

- `.tag` uses the place identity. A re-sort after an edit then keeps the selection.
- `Image(pin.glyph)` reads a Lucide symbol set from `Symbols.xcassets`
  (`docs/iconography.md`). The pin background is the color of the largest category.
- The spoken summary names the place, address, category, total, and record count.
  With hidden amounts, it leaves out the total, and `totalText` is empty.
- `.safeAreaInset` keeps pins and the MapKit attribution out from under the card.
- Read the visible region with `onMapCameraChange(frequency: .onEnd)`, not on each
  frame, when search or filters need it.

## Search

```swift
@MainActor
@Observable
final class PlaceSearch: NSObject, MKLocalSearchCompleterDelegate {
    private(set) var completions: [MKLocalSearchCompletion] = []
    private(set) var failed = false
    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.pointOfInterest, .address]
    }

    func update(query: String, region: MKCoordinateRegion?) {
        if let region { completer.region = region }
        completer.queryFragment = query
    }

    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let results = completer.results
        MainActor.assumeIsolated { completions = results; failed = false }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        MainActor.assumeIsolated { failed = true }
    }

    func resolve(_ completion: MKLocalSearchCompletion) async throws -> MKMapItem? {
        let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: completion)).start()
        return response.mapItems.first
    }
}
```

`MainActor.assumeIsolated` assumes that the completer calls its delegate on the
main thread. The completer is created on the main actor; check this assumption in
a test before you rely on it. Merge saved places before the completions in the
view state. Put the search text only in the request; never log it.

## Map item to place

```swift
func describe(_ item: MKMapItem) -> (name: String?, address: String?, latitude: Double, longitude: Double, id: MKMapItem.Identifier?) {
    let address = item.address?.shortAddress ?? item.address?.fullAddress
    let coordinate = item.location.coordinate
    return (item.name, address, coordinate.latitude, coordinate.longitude, item.identifier)
}

func lookUp(_ identifier: MKMapItem.Identifier) async throws -> MKMapItem {
    try await MKMapItemRequest(mapItemIdentifier: identifier).mapItem
}
```

Build the Core `GeoLocation` with its throwing initializer, so invalid coordinates
fail at the boundary. `MKMapItem.Identifier` can refresh a place later, but `Place`
does not store it now (see SKILL.md).

## Current place

```swift
func currentPlaceName(at location: CLLocation) async throws -> MKMapItem? {
    guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
    return try await request.mapItems.first
}

@MainActor
func currentLocation() async throws -> CLLocation? {
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    for try await update in CLLocationUpdate.liveUpdates() {
        if update.authorizationDenied || update.authorizationDeniedGlobally { return nil }
        if let location = update.location { return location }
    }
    return nil
}
```

The loop ends at the first position, so updates stop when the task ends. Cancel the
task when the Location level closes. Map `CLLocationManager.authorizationStatus`
to the three states of the [Places report design](places-report.md): Not asked, Allowed, and Denied (`.restricted`
counts as Denied).

## Deprecated in iOS 26

Observed in the Xcode 27.0 SDK headers:

| Deprecated | Use |
| --- | --- |
| `CLGeocoder` ("Use MapKit") | `MKReverseGeocodingRequest`, `MKGeocodingRequest` |
| `MKMapItem.placemark`, `MKPlacemark` | `MKMapItem.location`, `address`, `addressRepresentations` |
| `MKMapItem(placemark:)` | `MKMapItem(location:address:)` |

The compiler warns for these with the iOS 26.0 target. Do not suppress the warning.
