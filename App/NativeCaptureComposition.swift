import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

/// The shipping composition reads every capture on this device. A cloud route is used only when the person chose a
/// provider with their own key in Settings > AI analysis.
enum NativeCaptureComposition {
    /// The cloud route is the person's choice in Settings > AI analysis, resolved when a capture opens.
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
        /// An isolated UI test gets the exact parser without a model. `-native-test-capture-cloud` adds a
        /// recipient that runs the same parser on the device, so the data review can be tested without a network;
        /// with `-native-test-capture-cloud-offline` its first analysis fails offline.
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
    /// A cloud recipient whose first analysis finds no connection. The next one reads the text on this device.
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
