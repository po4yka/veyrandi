# Map and place checks

Select lanes with [docs/testing.md](../../../../docs/testing.md) and
[ios-build-test](../../ios-build-test/SKILL.md). This file lists what each layer
can prove for a map feature.

## Core first

Place totals, refunds at a place, records left out of reports, Not on the map, and
two places with one name are Core rules. Test them with Swift Testing at the report
boundary before any view work. The [Places report design](places-report.md) names the existing tests:
`LedgerEventPlaceTests`, `FinancialReportPlaceTests`, and
`AcceptedAnnotationsTests.theReviewedPlaceReachesTheAcceptedEvent`.

## Adapter

- Test the conversion from map item values to `Place` with plain values: name,
  coordinates, address, and invalid coordinates. Do not call Apple Maps in a unit
  test; inject the search and geocoding results.
- Test the save order of the Location level from the Places report design: chosen saved place,
  chosen result, retyped current place, exact name, new place without a position.
  A new place is added only in the same write as its record.
- Test failure paths: search failure, no result, slow result, cancelled task, and
  denied access. Each keeps manual entry possible.

## Previews

Use synthetic places, as `DifferenceCard+Previews.swift` does for amounts. Cover
the summary, one selected place, hidden amounts, location denied, an empty scope,
Russian, and one accessibility text size. Map tiles can fail to load in a
preview; the list view has no map dependency, so preview it too. No real
addresses of people.

```swift
#Preview("Places map") {
    @Previewable @State var selection: UUID?
    PlacesMap(
        pins: [
            PlacePin(id: UUID(), name: "Central Market", address: "1 Example Street",
                     coordinate: CLLocationCoordinate2D(latitude: 41.7151, longitude: 44.8271),
                     glyph: "basket", totalText: "€48.30",
                     spokenSummary: "Central Market, 1 Example Street, Groceries, 48.30 euros, 2 records")
        ],
        showsUserLocation: false, selection: $selection)
}
```

## UI tests on a Simulator

Use a dedicated Simulator (`AGENTS.md`). Set a synthetic position and reset the
permission so each test starts from a known state:

```swift
@MainActor
func setSyntheticLocation() {
    XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 41.7151, longitude: 44.8271))
}

@MainActor
func resetLocationPermission(_ app: XCUIApplication) {
    app.resetAuthorizationStatus(for: .location)
}
```

`XCUIDevice.location` is available from iOS 16.4. From a shell,
`xcrun simctl location <device> set <latitude>,<longitude>` and
`xcrun simctl location <device> clear` do the same. Use synthetic coordinates only.

- Test the list equivalent for every map assertion: totals, order, and the place
  card content can be read without map tiles.
- Add the Places page, its card, the filters sheet, and the list to the audit in
  `UITests/ShellAccessibilityTests.swift` ([ios-accessibility](../../ios-accessibility/SKILL.md)).
- Test the three permission states: Not asked, Allowed, and Denied.

## Manual checks

These need a person or a device and are not proven by the tests above. Report each
one that did not run:

- Map tiles and attribution with no network.
- VoiceOver order: card first, then pins; the spoken pin label. On an iOS 27
  Simulator, a UI test can check the order and the spoken text with
  `XCUIDevice.shared.voiceOverService` inside `if #available(iOS 27, *)`. Map
  tiles are not in that test, so a person still checks the map on iOS 26 and 27.
- Pan, zoom, rotation, and a tap on the selected pin.
- Performance with many places. Measure with
  [ios-performance](../../ios-performance/SKILL.md) before you choose clustering.
- iPad resizing and the 360 pt card at the trailing corner.
