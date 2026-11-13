# Capture UI and input sources

Each snippet typechecks for iOS 26.0 and iOS 27.0 Simulator targets with the Xcode
27.0 SDK and the project Swift settings: Swift 6 mode, warnings as errors, the
upcoming features, and `nonisolated` default actor isolation.

## Document camera

`VNDocumentCameraViewController` is a UIKit view controller (iOS 13). Wrap it for
SwiftUI. Its delegate protocol is not isolated, so the coordinator uses an isolated
conformance (`@MainActor` before the protocol name).

```swift
struct DocumentCamera: UIViewControllerRepresentable {
    let onFinish: @MainActor ([CGImage]) -> Void
    let onCancel: @MainActor () -> Void
    let onFailure: @MainActor (any Error) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    @MainActor
    final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
        let parent: DocumentCamera
        init(parent: DocumentCamera) { self.parent = parent }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
        ) {
            let pages = (0..<scan.pageCount).compactMap { scan.imageOfPage(at: $0).cgImage }
            parent.onFinish(pages)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error) {
            parent.onFailure(error)
        }
    }
}
```

Show the camera route only when `VNDocumentCameraViewController.isSupported` is true.
Present it with `fullScreenCover` and `.ignoresSafeArea()`. The photo route needs no
permission:

```swift
if VNDocumentCameraViewController.isSupported {
    Button("Scan receipt", systemImage: "doc.viewfinder") { showsCamera = true }
        .fullScreenCover(isPresented: $showsCamera) {
            DocumentCamera(onFinish: { _ in showsCamera = false },
                           onCancel: { showsCamera = false },
                           onFailure: { _ in showsCamera = false })
                .ignoresSafeArea()
        }
}
PhotosPicker("Choose photo", selection: $photo, matching: .images)
```

The scan has `pageCount` and `imageOfPage(at:)`. A receipt is usually one page; a
statement can have several (F-016).

On iOS 27, the picker can remove location and caption metadata from the selected
photo (`PHPickerMetadataOptions`, `PHPicker.h`) and can start with search text.
The receipt route does not need the photo location, so remove it. Review the
change with [ios-privacy](../../ios-privacy/SKILL.md):

```swift
if #available(iOS 27, *) {
    PhotosPicker("Choose photo", selection: $photo, matching: .images)
        .photosPickerMetadataOptions([.removeLocation, .removeCaptions])
        .photosPickerSearchText(String(localized: "receipt", bundle: VeyrandiTypography.localizationBundle))
} else {
    PhotosPicker("Choose photo", selection: $photo, matching: .images)
}
```

The search text is a `String` that the person sees, so localize it with
[ios-localization](../../ios-localization/SKILL.md), through `VeyrandiTypography.localizationBundle`.

## Live scanner (optional)

`DataScannerViewController` (iOS 16) shows the camera with live text highlights. Text
recognition can target currency (`textContentType: .currency`, iOS 17). It needs a
supported device (`isSupported`: A12 Bionic or later) and camera access without
restrictions (`isAvailable`): check both.

```swift
@MainActor
func makeTotalScanner() -> DataScannerViewController? {
    guard DataScannerViewController.isSupported, DataScannerViewController.isAvailable else { return nil }
    return DataScannerViewController(
        recognizedDataTypes: [.text(languages: ["en-US", "ru-RU"], textContentType: .currency)],
        qualityLevel: .accurate,
        recognizesMultipleItems: true,
        isHighlightingEnabled: true)
}
```

`isAvailable` is false when the person has not granted camera access or a restriction
such as Screen Time blocks the camera. The delegate reports
`becameUnavailableWithError` with `.unsupported` or `.cameraRestricted`. The scanner
gives text, not a draft; its result still goes through candidates and review. Prefer
the document camera unless the owner selects live scanning.

## Live Text on a stored image

`ImageAnalyzer` (iOS 16) gives a `transcript` of the whole image. It has no line
regions in its Swift interface, so it cannot drive the source highlight. Use Vision for
extraction.

```swift
func liveTextTranscript(_ image: UIImage) async throws -> String? {
    guard ImageAnalyzer.isSupported else { return nil }
    var configuration = ImageAnalyzer.Configuration(.text)
    configuration.locales = ["en-US", "ru-RU"]
    let analysis = try await ImageAnalyzer().analyze(image, configuration: configuration)
    return analysis.hasResults(for: .text) ? analysis.transcript : nil
}
```

## PDF input (F-016)

A PDF page with a text layer gives text directly. A scanned page has no text and goes to
Vision as an image. A locked document reports its limit and creates nothing. Only an
encrypted document can be locked; PDFKit opens one with an empty password
automatically.

```swift
enum PDFInput {
    case text([String])
    case scanned([CGImage])
    case locked
    case unreadable
}

func readPDF(at url: URL) throws -> PDFInput {
    guard let document = PDFDocument(url: url) else { return .unreadable }
    if document.isLocked { return .locked }
    var texts: [String] = []
    var images: [CGImage] = []
    for index in 0..<document.pageCount {
        try Task.checkCancellation()
        guard let page = document.page(at: index) else { continue }
        if let text = page.string, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            texts.append(text)
        } else if let image = page.thumbnail(of: CGSize(width: 1_600, height: 2_200), for: .mediaBox).cgImage {
            images.append(image)
        }
    }
    if !texts.isEmpty, images.isEmpty { return .text(texts) }
    return images.isEmpty ? .unreadable : .scanned(images)
}
```

A document with both text and scanned pages returns its scanned pages here; the
feature decides how to merge them. Do not ask for a password in this flow unless F-016
selects it.

## Propose the crop area

For a photo, a shared image, or a scanned PDF page, F-015 asks for a crop before
processing. Vision can propose the receipt area; the person confirms or moves it.

```swift
func proposedReceiptArea(_ image: CGImage) async throws -> NormalizedRect? {
    let request = DetectDocumentSegmentationRequest()
    return try await request.perform(on: image, orientation: nil)?.boundingBox
}
```

The proposal is a rectangle around the detected document; it can miss or include too
much. The crop control is app UI and follows DESIGN.md.

## Prepare the image

Downscale with ImageIO before recognition. It applies the orientation and limits memory.
The size limit is a starting value; measure it on a device.

```swift
func downscaledImage(from data: Data, maxPixelSize: Int = 3_000) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        kCGImageSourceShouldCacheImmediately: true,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
}
```

## Run off the main actor and cancel

The view model owns one task. A new source or a closed sheet cancels it. The work runs
in a `@concurrent` function, so it leaves the main actor.

```swift
@MainActor
@Observable
final class ReceiptExtraction {
    private(set) var page: RecognizedPage?
    private var task: Task<Void, Never>?

    func start(_ data: Data) {
        task?.cancel()
        task = Task {
            let result = await Self.recognize(data)
            guard !Task.isCancelled else { return }
            page = result
        }
    }

    func cancel() { task?.cancel() }

    @concurrent
    nonisolated private static func recognize(_ data: Data) async -> RecognizedPage? {
        guard let image = downscaledImage(from: data) else { return nil }
        return try? await recognizeReceipt(
            image, languages: [Locale.Language(identifier: "en-US"), Locale.Language(identifier: "ru-RU")])
    }
}
```

In the feature, do not discard errors with `try?`: map them to the failure states of
F-015 (unreadable, failed processing, cancelled).

## Source highlight in the review

Vision regions are normalized. Convert them to the displayed image size with the origin
at the upper left.

```swift
struct SourceHighlight: View {
    let image: Image
    let region: NormalizedRect?

    var body: some View {
        image.resizable().scaledToFit()
            .overlay {
                GeometryReader { proxy in
                    if let region {
                        let rect = region.toImageCoordinates(proxy.size, origin: .upperLeft)
                        Rectangle().strokeBorder(.tint, lineWidth: 2)
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                            .accessibilityHidden(true)
                    }
                }
            }
            .accessibilityLabel(Text("Receipt image"))
    }
}
```

The overlay matches the image only when the image fills the measured frame; keep the
aspect ratio of the container equal to the image. The tint marks the selected source, a
selection, as DESIGN.md section 9 allows.

## Review accessibility

- Each extracted field is a native form row: label, value, and state ("Check this
  value", "Several totals found"). State is text, not color only.
- Moving between fields updates the highlight. VoiceOver reads the field, not the
  rectangle.
- The image zooms with a standard gesture and has an accessible label. The recognized
  text of the selected field is also shown as text, so a person who cannot see the
  image can compare.
- Hidden amounts mode masks extracted amounts in the review and in spoken values
  ([ios-amount-display](../../ios-amount-display/SKILL.md#hidden-amounts)).
