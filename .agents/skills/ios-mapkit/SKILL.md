---
name: ios-mapkit
description: Build and verify Veyrandi maps and places with SwiftUI MapKit and Core Location, including the Analytics Places report, the record Location level, place search, reverse geocoding, when-in-use location, and map privacy. Use when a change adds or changes a map, a place, place search, or location access.
---

# Veyrandi maps and places

This skill turns the place and map decisions into SwiftUI MapKit work. It does not
decide product behavior. The Places report is in `Sources/VeyrandiUI/Places`, and
the Location level is `NativeLocationLevel` in `Sources/VeyrandiUI/LocationPicker`. A change to location data needs
a new review of the usage description and `App/PrivacyInfo.xcprivacy`, and of the manifest of each
extension that the change touches (`AGENTS.md`).

## Sources

Each source owns its part. Report a conflict; do not resolve it in code.

| Topic | Owner |
| --- | --- |
| Maps have a location/list equivalent; denied location leaves the page usable; a place keeps its map position; consent and Location level text; the Places report | [DESIGN.md](../../../DESIGN.md) section 8 (owner decision 2026-10-11) |
| Places report composition, card, list, filters, search order, states, iPad layout, open items | [Places report design](references/places-report.md) |
| Place data is optional; unavailable map routes keep manual entry and local views | [Product decisions](../../../docs/product-decisions.md) |
| Purchase location, location precision (open), location kept out of diagnostics | [F-017](../../../docs/features/records/f-017-attachments-and-location.md) |
| `Place`, `GeoLocation`, the event place reference | [Data model](../../../docs/data-model.md) and `Sources/VeyrandiCore/Domain/Records/Journal/Contexts.swift` |
| Hidden values in text, accessibility values, and charts | [Execution and privacy](../../../docs/architecture/execution-and-privacy.md) |
| Shared spaces, export, and restore of records with places | [Security and recovery](../../../docs/architecture/security-and-recovery.md) |

## Domain boundary

- `Place` has a name, an optional `GeoLocation` (latitude, longitude, optional
  accuracy in meters), and an optional address string. A record refers to one
  place through `LedgerEventAnnotations.place`, a `ScopedReference<Place>` in the
  space of the event. Reports group by place with `FinancialReportGrouping.place`.
- Keep MapKit and Core Location types out of `VeyrandiCore`. Convert an
  `MKMapItem` to a `Place` at the adapter boundary: name, `location.coordinate`,
  and the address text. Validation of `GeoLocation` stays in Core.
- A record refers to a place, not to a name. Two places with one name stay apart.
  A name saved without a search result is a place without a map position.
- `Place` has no field for an `MKMapItem.Identifier` now. The Places report design treats the
  search result reference as that identifier. Adding the field is a data model
  change: follow the pre-release policy (change the model directly, no migration).
- Place totals come from Core report rules (refunds lower a place total; a record
  left out of reports counts nowhere). A view never sums amounts itself.

## Map and Places report

Details and typechecked code are in [SwiftUI map](references/swiftui-map.md).

- One `Map(position:selection:)` with one `Annotation` per place, tagged with the
  place identity, not a sort index. Style
  `.standard(emphasis: .muted, pointsOfInterest: .excludingAll)`.
- The place card is an overlay in `.safeAreaInset(edge: .bottom)`, not a `.sheet`
  (a sheet covers the tab bar on iPhone and centers on iPad). One card height for
  all states; content scrolls inside it.
- The place card and the pin labels float above the map, so they are glass through
  `lumenFloating`, also when they show a value
  ([DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light)).
  `Sources/VeyrandiUI/Places/NativePlacesPage.swift` is the pattern. Put no glass
  control on them and no material under them.
- Each pin has one accessibility label: place, address, category, total, and
  record count. The list view is the location/list equivalent and is complete
  without the map. Use the [accessibility patterns](../ios-accessibility/references/swiftui-patterns.md).
- Hidden amounts remove pin amounts and mask card figures, also in spoken text.
- Amount text on pins, the card, and the list (totals, hidden mode, spoken
  amounts) follows [ios-amount-display](../ios-amount-display/SKILL.md). Place
  names, addresses, and count phrases such as "2 records" follow
  [ios-localization](../ios-localization/SKILL.md).
- Selection motion follows [ios-motion-design](../ios-motion-design/SKILL.md);
  with Reduce Motion the selection is a static change.
- Clustering is an open item in the Places report design. SwiftUI `Map` has no clustering API
  in the iOS 26 or 27 SDK. `MKMapView` has `clusteringIdentifier` on its annotation
  views. Ask the owner before you choose a UIKit map or app-side grouping.

## Place search and current place

- Search as the person types with `MKLocalSearchCompleter`; resolve the chosen
  completion with `MKLocalSearch`. Saved places come first (Places report design order).
- Name the current place with `MKReverseGeocodingRequest`. `CLGeocoder` is
  deprecated in iOS 26 ("Use MapKit"); do not use it. Use `MKGeocodingRequest`
  for an address string.
- Read addresses from `MKMapItem.address` and `addressRepresentations` (iOS 26).
  `MKMapItem.placemark` and `MKPlacemark` are deprecated in iOS 26.
- iOS 27 adds only point-of-interest categories to MapKit. The app floor is iOS
  27.0, so they need no `#available`.
- Search works with location access off. A failed or slow search keeps the typed
  name and allows a place without a map position.

## Location access

- Ask for when-in-use access only, at the moment the person uses a location
  feature. No background location, no "Always", and no location updates while
  the feature is not on screen.
- `MapUserLocationButton` shows only when access is allowed (Places report design). Denied
  access shows the Location is off line and leaves search, the list, and saved
  places usable.
- Before you change `NSLocationWhenInUseUsageDescription`, compare its text with the
  consent text in DESIGN.md section 8 and the Places report design. Do not say that data stays
  on the device. Localize it in `App/InfoPlist.xcstrings`.
- Review collected data and the privacy manifest with
  [ios-privacy](../ios-privacy/SKILL.md). Apple Maps receives the search text,
  the map area, and, for the current place, the position. Location stays out of
  diagnostics (F-017), and out of logs and test artifacts (`AGENTS.md`).

## Platforms

- iPad: the card floats at the trailing bottom corner, 360 pt wide; pins use the
  full map width. Check resizing with [ipados-adaptive](../ipados-adaptive/SKILL.md).
- Mac: the map and search code typechecks for macOS 26, but `CLServiceSession`
  is unavailable on macOS. Keep that call in an iOS path. See
  [macos-readiness](../macos-readiness/SKILL.md).

## Verification

Select checks for the affected boundary under
[local acceptance](../../../docs/testing.md#select-local-checks). [Checks](references/checks.md)
lists what each boundary has: Core report tests, the adapter, previews with synthetic
places, UI tests with a simulated location and reset permissions, and a Simulator render. Name what did not run: MapKit tile
rendering offline, VoiceOver over pins, gestures, and performance with many
places stay manual checks.
