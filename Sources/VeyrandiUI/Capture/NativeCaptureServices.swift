public import SwiftUI
public import VeyrandiApplication

/// The capture adapters that the app composes. The UI layer depends only on the application protocols.
public struct NativeCaptureServices: Sendable {
    public let onDevice: any NativeCaptureExtractor
    public let recognizer: any NativeCaptureTextRecognizer
    public let transcriber: any NativeCaptureTranscriber
    /// Resolves the cloud route that the person chose in Settings > AI analysis, if any.
    public let cloud: (any NativeCaptureCloudRouting)?

    public init(
        onDevice: any NativeCaptureExtractor, recognizer: any NativeCaptureTextRecognizer,
        transcriber: any NativeCaptureTranscriber, cloud: (any NativeCaptureCloudRouting)? = nil
    ) {
        self.onDevice = onDevice; self.recognizer = recognizer; self.transcriber = transcriber; self.cloud = cloud
    }
}

extension NativeCaptureServices {
    /// The one availability state of a method, read when the chooser appears and when the person returns from
    /// Settings. A failure that happens later still shows inside the method.
    public func methodState(_ source: NativeCaptureSource, locale: Locale) async -> NativeCaptureMethodState {
        let off = await cloud?.analysisIsOff() ?? false
        guard source == .voice, !off else {
            return .resolve(source, analysisOff: off, microphoneDenied: false, voice: nil)
        }
        return .resolve(
            source, analysisOff: off, microphoneDenied: await transcriber.microphoneDenied(),
            voice: await transcriber.readiness(localeIdentifier: locale.identifier))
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
