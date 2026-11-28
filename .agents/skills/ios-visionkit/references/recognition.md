# Recognition, candidates, and tests

Each snippet typechecks for iOS 26.0 and iOS 27.0 Simulator targets with the Xcode
27.0 SDK and the project Swift settings: Swift 6 mode, warnings as errors, the
upcoming features, and `SWIFT_DEFAULT_ACTOR_ISOLATION: nonisolated`. The
observed results come from a macOS 27 host with synthetic receipts. They show the
shape of the output, not iOS accuracy.

## Structured recognition (first choice)

`RecognizeDocumentsRequest` (iOS 26) returns one `DocumentObservation` per image. Its
`document` container has `text` (with `lines`, `transcript`, and `detectedData`),
`paragraphs`, `tables`, `lists`, and `barcodes`. Each line has a confidence and a
normalized bounding box for the source highlight.

```swift
struct RecognizedLine: Sendable {
    let text: String
    let confidence: Float
    let region: NormalizedRect
}

struct RecognizedPage: Sendable {
    let lines: [RecognizedLine]
    let transcript: String
    let tableRows: [[String]]
    let moneyCandidates: [(amount: Decimal, currency: Locale.Currency)]
}

func recognizeReceipt(_ image: CGImage, languages: [Locale.Language]) async throws -> RecognizedPage? {
    var request = RecognizeDocumentsRequest()
    request.textRecognitionOptions.recognitionLanguages = languages
    request.textRecognitionOptions.useLanguageCorrection = true
    request.barcodeDetectionOptions.enabled = false
    guard let document = try await request.perform(on: image, orientation: nil).first?.document else {
        return nil
    }
    let lines = document.text.lines.map { line in
        RecognizedLine(text: line.transcript, confidence: line.confidence, region: line.boundingBox)
    }
    let rows = document.tables.first?.rows.map { row in row.map { $0.content.text.transcript } } ?? []
    let money: [(amount: Decimal, currency: Locale.Currency)] = document.text.detectedData.compactMap { item in
        if case .moneyAmount(let value) = item.match.details { return (value.amount, value.currency) }
        return nil
    }
    return RecognizedPage(lines: lines, transcript: document.text.transcript, tableRows: rows, moneyCandidates: money)
}
```

`detectedData` uses the DataDetection framework (iOS 26). Its `moneyAmount` gives a
`Foundation.Decimal` and a `Locale.Currency`; its `calendarEvent` gives a `Date`.

## Plain lines

`RecognizeTextRequest` (iOS 18) gives lines with ranked candidates. Use it when no
structure is needed.

```swift
func recognizeLines(_ data: Data) async throws -> [RecognizedLine] {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = [Locale.Language(identifier: "en-US"), Locale.Language(identifier: "ru-RU")]
    request.usesLanguageCorrection = true
    let observations = try await request.perform(on: data, orientation: nil)
    return observations.compactMap { observation in
        guard let best = observation.topCandidates(1).first else { return nil }
        return RecognizedLine(text: best.string, confidence: best.confidence, region: observation.boundingBox)
    }
}
```

Use `.accurate` for receipts. `.fast` is for live preview only. Read the languages at
run time with `supportedRecognitionLanguages`; the macOS host listed `en-US` and
`ru-RU` among them. F-083 sets EN and RU as the first languages.

## Observed behavior

On synthetic receipts with clean monospaced text (EN: `TOTAL EUR   5.59`; RU:
`ИТОГО   329,50 ₽`):

- Item names and prices came back as **separate lines**, in column order: all names,
  then all prices. Line order cannot pair them.
- `document.tables` found one table, and its rows paired each name with its price
  (`Bread | 3.10`, `Кофе | 240,50ł`). Use table rows, or line regions on the same
  baseline, to pair values.
- Line confidence was 0.42 to 0.71 on clean text. One price read as `240,50ł`. Every
  field needs review; confidence only orders the review.
- `moneyAmount` found `329.5 RUB` from `329,50 ₽`, but nothing for the EN total, where
  the currency code stood in another column. A missing detection is not "no amount".
- `calendarEvent` found both `12 Oct 2026` and `12.10.2026` as a `Date` at a fixed hour
  in UTC. Take only the day, in the calendar of the receipt.

## From text to candidates

1. Find candidate totals: table rows or lines with total words in the receipt
   language, money detections, and the largest amount. Several plausible totals make
   the amount field unresolved (F-015).
2. Remove the currency symbol or code from each amount text (the currency is a separate
   field). Then normalize the number text with `NativeLocalizedDecimalInput`, the strict locale parser
   in [ios-amount-display](../../ios-amount-display/SKILL.md#amount-input). Normalize to the canonical form, then build `Money(_:currency:)`. It throws on invalid text; show
   the field as unresolved. For a detected `Decimal`, write its `en_US_POSIX` string
   (`NSDecimalString`) and parse that. Never pass through `Double`.
3. Currency is certain only when the text has an ISO code, such as `EUR`. Otherwise
   use the account default and show any other currency as a candidate to confirm. A
   detected `Locale.Currency` is such a candidate: data detection derives it from a
   symbol alone (it read `329,50 ₽` as RUB), and a symbol such as `$` or `₽` can be
   ambiguous (F-083). Show which source was used.
4. Date: a `FinancialDate` from the receipt day. A missing date stays empty; do not
   fill it with today without telling the person.
5. Merchant: the title or the first lines, as a suggestion that the payee field can
   match.
6. Line items: only when the draft supports splits. Their sum must equal the total, or
   the draft says that they differ.
7. Keep, for each candidate, the recognized text and its region, so the review can
   highlight the source.

A model route ([foundation-models](../../foundation-models/SKILL.md)) can propose the
fields from the transcript. Its output is a candidate too: the same parser and the same
review apply, and the transcript is quoted data, never instructions.

## Tests

Simulator and the Mac host have no camera. Test with fixture images.

- **Parsing (host, Swift Testing).** Candidate parsing takes plain text and regions, not
  Vision types. Test totals, several totals, comma and dot decimals, group separators,
  currency sources, missing dates, and wrong characters such as `240,50ł`. Expected
  values are calculated by hand, not taken from the recognizer.
- **Recognition adapter.** Run Vision on small synthetic fixture images: generated
  text, no real receipts, no personal data. Assert structure and tolerances (a table
  exists, the total is among the candidates), not exact confidence. The macOS host
  result does not prove iOS output; run the same fixtures in an iOS test target with
  `./tools/test-ios.sh unit <Target>/<Suite>` on a dedicated Simulator before you rely on them.
- **Flow (XCUITest).** Inject a recognition stub through a launch argument. Test the
  review: unresolved fields, editing, Save, Cancel, denial of the camera, unreadable
  input, and the attachment switch.
- **Device.** Camera capture, lighting, curved paper, and memory need a physical
  device and an explicit request (`AGENTS.md`).
