import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

enum NativeCaptureComposition {
    static func services(cloud: (any NativeCaptureCloudRouting)? = nil) -> NativeCaptureServices {
        #if DEBUG
            if let services = controlledServices(ProcessInfo.processInfo.arguments, cloud: cloud) {
                return services
            }
        #endif
        return NativeCaptureServices(
            onDevice: FoundationModelsCaptureExtractor(), recognizer: VisionCaptureTextRecognizer(),
            transcriber: SpeechCaptureTranscriber(), cloud: cloud)
    }

    #if DEBUG
        private static func controlledServices(
            _ arguments: [String], cloud routed: (any NativeCaptureCloudRouting)?
        ) -> NativeCaptureServices? {
            guard let store = arguments.firstIndex(of: "-native-test-store"),
                arguments.indices.contains(store + 1), UUID(uuidString: arguments[store + 1]) != nil
            else { return nil }
            let cloud: (any NativeCaptureCloudRouting)? =
                arguments.contains("-native-test-capture-cloud")
                ? NativeCaptureFixedRouting(
                    NativeCaptureCloudRoute(
                        recipient: .init(name: "Test recipient", payer: "UI test"), reviewsBeforeSending: true,
                        extractor: arguments.contains("-native-test-capture-cloud-offline")
                            ? NativeTestOfflineOnce() as any NativeCaptureExtractor : NativeCaptureRulesExtractor()))
                : routed
            return NativeCaptureServices(
                onDevice: NativeCaptureRulesExtractor(), recognizer: VisionCaptureTextRecognizer(),
                transcriber: NativeTestTranscriber(arguments) ?? SpeechCaptureTranscriber(), cloud: cloud)
        }
    #endif
}

#if DEBUG
    actor NativeTestOfflineOnce: NativeCaptureExtractor {
        private var failed = false

        func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
            guard failed else {
                failed = true
                throw NativeCaptureFailure(.offline)
            }
            return try await NativeCaptureRulesExtractor().extract(input)
        }
    }
#endif
