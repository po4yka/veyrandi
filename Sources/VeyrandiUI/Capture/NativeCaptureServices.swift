public import SwiftUI
public import VeyrandiApplication

/// The capture adapters that the app composes. The UI layer depends only on the application protocols.
public struct NativeCaptureServices: Sendable {
    public let onDevice: any NativeCaptureExtractor
    public let recognizer: any NativeCaptureTextRecognizer
    public let transcriber: any NativeCaptureTranscriber
    /// A cloud route exists only when the composition provides one. None is provided now.
    public let cloud: NativeCaptureCloudRoute?

    public init(
        onDevice: any NativeCaptureExtractor, recognizer: any NativeCaptureTextRecognizer,
        transcriber: any NativeCaptureTranscriber, cloud: NativeCaptureCloudRoute? = nil
    ) {
        self.onDevice = onDevice; self.recognizer = recognizer; self.transcriber = transcriber; self.cloud = cloud
    }
}

extension EnvironmentValues {
    @Entry public var nativeCaptureServices: NativeCaptureServices?
}

extension View {
    public func nativeCapture(_ services: NativeCaptureServices?) -> some View {
        environment(\.nativeCaptureServices, services)
    }
}
