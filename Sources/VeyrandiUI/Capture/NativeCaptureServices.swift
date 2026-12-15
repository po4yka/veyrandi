public import SwiftUI
public import VeyrandiApplication

public struct NativeCaptureServices: Sendable {
    public let onDevice: any NativeCaptureExtractor
    public let recognizer: any NativeCaptureTextRecognizer
    public let transcriber: (any NativeCaptureTranscriber)?
    public let cloud: (any NativeCaptureCloudRouting)?

    public init(
        onDevice: any NativeCaptureExtractor, recognizer: any NativeCaptureTextRecognizer,
        transcriber: (any NativeCaptureTranscriber)?, cloud: (any NativeCaptureCloudRouting)? = nil
    ) {
        self.onDevice = onDevice; self.recognizer = recognizer; self.transcriber = transcriber; self.cloud = cloud
    }
}

extension NativeCaptureServices {
    public func methodState(_ source: NativeCaptureSource, locale: Locale) async -> NativeCaptureMethodState {
        let off = await cloud?.analysisIsOff() ?? false
        guard source == .voice, !off, let transcriber else {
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
