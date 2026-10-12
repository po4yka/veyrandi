# Evidence

Observed on 2026-10-12.

## Authoring checks

- `ios-charts`: the snippets typecheck for `arm64-apple-ios26.0-simulator`,
  Swift 6, Xcode 27 SDK. The Charts interface confirms `Decimal` as `Plottable`,
  `chartXSelection`, `chartGesture`, and `SectorMark` from iOS 17, and `BarPlot`
  and `LinePlot` from iOS 18.
- `ios-amount-display`: a scratch package that depends on `VeyrandiCore` and
  `VeyrandiUI` built for the Mac host and the iOS 26.0 Simulator triple; its tests
  passed on the host. A host probe recorded the EN and RU strings with their
  Unicode scalars, the half-even rounding of the currency style, and the lenient
  `ru_RU` parse cases. The strings come from macOS, not the iOS runtime.
- `ios-localization`: the three catalogs were read by script (72 keys in the
  package catalog, all `en` and `ru`, 6 plural entries). The plural shape comes
  from that catalog. The snippets typecheck.
- `ios-mapkit`: the snippets and the XCUITest helpers typecheck. The SDK headers
  confirm `MKAddress`, `MKAddressRepresentations`, `MKGeocodingRequest`, and
  `MKReverseGeocodingRequest` in iOS 26, the deprecation of `CLGeocoder`,
  `MKPlacemark`, and `MKMapItem.placemark`, and no clustering API in SwiftUI `Map`.
- `ios-speech`: the snippets typecheck. The Speech interface marks
  `AnalyzerInputConverter`, `CaptureInputSequenceProvider`, and
  `AssetInputSequenceProvider` as iOS 27. On the macOS 27 host, `SpeechTranscriber`
  listed no Russian locale and `DictationTranscriber` listed `ru_RU`. A synthetic
  English recording transcribed "four fifty" as 450.
- `ios-visionkit`: the snippets typecheck. `RecognizeDocumentsRequest` and
  `RecognizeTextRequest` ran on the Mac host against generated EN and RU receipts:
  line confidence was 0.42 to 0.71 on clean text, one price read as `240,50ł`, and
  data detection read a currency from a symbol alone.

## Review

Two independent reviews covered the six skills. They found 2 high, 4 medium, and
13 low defects and one open question; all defects are fixed, and the open
question (selection persistence with `chartGesture`) is marked unverified. The main fixes: the Over time day selection
compares day starts; the live speech capture stops the microphone on every exit
path; the capture pipeline has a crop step (F-015); the widget amount rule follows
DESIGN.md section 16; the hero sign behavior of `HeroFigure` is stated; a detected
currency is a candidate unless the text has an ISO code; the localization and
amount skills agree on their boundary.

## Checks

- `python3 tools/verify-skills.py` verified 44 skills.
- `test_skill_integrity` failed on the first run because its temporary tree did
  not hold the feature documents that `ios-localization` links to. The fixture now
  copies each linked document; the tests pass.
- `./tools/check.sh` passed on an isolated export of `HEAD` plus this change:
  1,805 Python tests, 44 verified skills, and production line coverage 93.13%
  against the floor 93.08%. The shared checkout held unrelated mockup work from
  another session.
- `./tools/openspec.sh validate add-native-feature-skills --strict --no-interactive`
  passed with `skip_specs: true`. `npm run -s spec:check` passed.

## Not run

- No Simulator or device run: map rendering and tiles, microphone capture,
  speech models on iOS, camera capture, chart selection persistence with
  `chartGesture`, and VoiceOver output. Each skill marks these as unverified.

TDD for app behavior is not applicable: skills, guides, and a test fixture only.
