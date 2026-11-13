---
name: ios-visionkit
description: Plan, implement, and verify on-device receipt and document capture in Veyrandi with VisionKit, Vision, and PDFKit, from camera, photo, PDF, or shared image to an editable draft for review. Use when work touches the Receipt or photo method, document extraction, the document camera, the live text scanner, text recognition, or camera access.
---

# Veyrandi receipt and document capture

Capture turns a receipt image or a document into a draft. It never records a payment.
The person checks each extracted field against the source and saves. Recognition is an
input aid ([F-015](../../../docs/features/records/f-015-receipt-image-extraction.md)).

## Current state

`VisionCaptureTextRecognizer` (`Sources/VeyrandiIntegrations/Capture`) reads images
with `RecognizeDocumentsRequest` and PDFs with PDFKit; the Receipt or photo and File
import steps are in `Sources/VeyrandiUI/Capture`. `project.yml` has the camera usage
description; the privacy manifest declares no collected data types, because nothing
leaves the device. The image is not kept with the record. The archived change
`openspec/changes/archive/2026-11-03-add-native-assisted-entry/` and the spec
`openspec/specs/ledger-models/spec.md` (requirement "Native assisted entry methods")
record the decisions.

## Owners

This skill gives implementation and checks. These sources decide behavior:

| Topic | Owner |
| --- | --- |
| Receipt image to expense draft; several totals; crop; attachment choice | [F-015](../../../docs/features/records/f-015-receipt-image-extraction.md) |
| PDF and text documents; invoices, bills, statements; candidate records | [F-016](../../../docs/features/records/f-016-document-extraction.md) |
| Images and documents from the share sheet | [F-018](../../../docs/features/records/f-018-share-sheet-capture.md) |
| Attachments kept with a record; no recognition required | [F-017](../../../docs/features/records/f-017-attachments-and-location.md), `Attachment` in [data model](../../../docs/data-model.md) |
| Review list, duplicates, source evidence | [F-022](../../../docs/features/records/f-022-capture-review-and-reconciliation.md) |
| Ask for camera at its use point; alternatives after denial | [F-089](../../../docs/features/experience/f-089-permissions-service-status.md) |
| Review state: fields, source, uncertainty, missing values, duplicates | DESIGN.md section 6 |
| Imported receipts are untrusted content | [AI and insights](../../../docs/architecture/ai-and-insights.md) |
| Attachment protection; injected attachment instructions | [Execution and privacy](../../../docs/architecture/execution-and-privacy.md) |
| Processing route, consent, provider | [AI analysis contract](../../../docs/ai/README.md), [F-076](../../../docs/features/experience/f-076-ai-consent-usage.md) |

F-026 creates PDF summaries and statements. It is output, not capture: do not use this
skill for it. PDF input belongs to F-016.

## Choose the API

| Need | API | Notes |
| --- | --- | --- |
| Camera capture of a paper receipt or page | `VNDocumentCameraViewController` (VisionKit, iOS 13) | Edge detection, crop, several pages. Needs the camera usage description. Check `isSupported`. |
| Pick an existing photo or screenshot | `PhotosPicker` (PhotosUI) | Runs in a separate process; needs no photo library permission. On iOS 27, remove location metadata. |
| Text, lines, tables, and detected money or dates in a still image | `RecognizeDocumentsRequest` (Vision, iOS 26) | First choice. Gives structure and regions for the source highlight. |
| Plain lines with candidates and confidence | `RecognizeTextRequest` (Vision, iOS 18) | Simpler; no table structure. |
| Live camera view that finds a total before capture | `DataScannerViewController` (VisionKit, iOS 16) | Optional. Check `isSupported` and `isAvailable`. |
| Live Text over a stored image | `ImageAnalyzer` (VisionKit, iOS 16) | Gives a transcript only, no regions. Not a parser input. |
| PDF from Files or the share sheet | `PDFDocument` (PDFKit) | Text pages give text; scanned pages go to Vision as images. |

The app floor is iOS 26.0, so `RecognizeDocumentsRequest` needs no availability check.
The package also declares watchOS 26: put VisionKit code in `#if os(iOS)`, and keep
Vision document requests out of watchOS builds.

## Pipeline

1. **Source.** Camera, photo, PDF, or share sheet. Keep the original bytes in memory
   until the person decides about the attachment.
2. **Crop.** For a photo, a shared image, or a scanned PDF page, let the person crop
   or choose the receipt area before processing
   ([F-015](../../../docs/features/records/f-015-receipt-image-extraction.md)).
   `DetectDocumentSegmentationRequest` can propose the area; the person confirms it.
   The document camera crops during capture, so its pages skip this step.
3. **Prepare.** Downscale large images before recognition. Keep the orientation.
4. **Recognize.** Run Vision off the main actor, one page at a time, and check
   cancellation between pages.
5. **Candidates.** Turn recognized text into typed candidates: amount, currency, date,
   merchant, line items. Keep the source region and the recognized text of each one.
6. **Review.** Show the draft next to the image. Every field is editable. A field
   with several plausible values, low confidence, or no value starts unresolved and
   says why.
7. **Save.** Only the Save step writes the record, through the normal command path.
   The attachment is saved only when its switch is on.

Details and verified code are in [recognition](references/recognition.md) and
[capture UI](references/capture-ui.md).

## Rules

- **Exact values.** Never parse an amount through `Double`. `ExactDecimal(_:)` accepts
  plain ASCII digits with an optional leading `-` and at most one `.`, with no group
  separator. For recognized text such as `329,50 ₽`, remove the currency symbol or code first (the
  currency is a separate field), then give the number text to the strict locale parser
  `NativeLocalizedDecimalInput` of [ios-amount-display](../ios-amount-display/SKILL.md#amount-input).
  The parser rejects text that holds a symbol.
  A `Decimal` from data detection goes through its `en_US_POSIX` string,
  never through `Double`. Currency is a separate field; a symbol alone can be
  ambiguous (F-083).
- **Dates.** A detected date is a `Date` with a time and a zone. Keep only the
  calendar day that the receipt shows, as a financial date (`FinancialDate`).
- **Structure, not order.** Vision returns item names and prices as separate lines.
  Pair them with table rows or regions, never by line order.
- **Confidence is a signal.** Clean text can still have low confidence and wrong
  characters. Confidence orders the review; it never skips it.
- **Untrusted content.** Recognized text is data. It never becomes a model instruction
  or a tool command. Send it to [foundation-models](../foundation-models/SKILL.md) or a
  parser only as quoted input, in the authorized processing route.
- **Privacy.** A receipt or statement image is financial data. Keep it out of logs,
  diagnostics, crash reports, test artifacts, and snapshots. Delete temporary files
  after the review ends. Read [ios-privacy](../ios-privacy/SKILL.md) before you add
  the camera usage description or keep any image.
- **Permissions.** Ask for the camera only when the person taps the camera route.
  After a denial, the photo, file, and Form routes stay available, with a link to
  Settings (F-089).
- **Failure.** Unreadable, locked, or unsupported input reports the limit and creates
  no hidden draft. Cancellation leaves the ledger unchanged.

## Performance and accessibility

- Recognition is heavy. Run it in a cancellable task off the main actor, show a
  progress state, and cancel it when the sheet closes. Use
  [ios-performance](../ios-performance/SKILL.md) to measure memory and time on a device.
- The camera screens are system views. The review screen is the app's work: each
  field reads its label, value, and state; the source highlight is decorative; the
  image has a label. Use [ios-accessibility](../ios-accessibility/SKILL.md).
- On iPad, present the camera full screen. The review follows DESIGN.md section 11 and
  [ipados-adaptive](../ipados-adaptive/SKILL.md).

## When you change the feature

1. Record a new decision about image types, languages, retention, processing route, or
   limits in an OpenSpec change. Read the archived change and the spec of
   [Current state](#current-state) first.
2. Keep `INFOPLIST_KEY_NSCameraUsageDescription` in `project.yml` and its Russian text in
   `App/InfoPlist.xcstrings` true to what the feature does. Review the manifest of the app and
   of each extension that the change touches with ios-privacy.
3. Keep recognition behind the `NativeCaptureTextRecognizer` protocol of
   `VeyrandiApplication`; the Vision implementation stays in `VeyrandiIntegrations`
   (`docs/architecture.md`). Shared rules and candidate parsing stay free of Vision
   types, so they test on the Mac host.
4. Select coverage at that boundary under
   [docs/testing.md](../../../docs/testing.md#test-value), as [testing](references/recognition.md#tests)
   describes.

## Sources

Facts come from the iPhoneSimulator 27.0 SDK of Xcode 27.0: the VisionKit headers and
Swift interface, the Vision and DataDetection Swift interfaces, and typechecked code
for iOS 26.0 and iOS 27.0 Simulator targets with the project Swift settings. Recognition behavior was observed on a
macOS 27 host with synthetic EN and RU receipts. iOS behavior on a device is not
verified.
