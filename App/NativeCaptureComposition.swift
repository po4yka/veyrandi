import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

/// The shipping composition reads and interprets every capture on this device. It provides no cloud route.
enum NativeCaptureComposition {
    static func services() -> NativeCaptureServices {
        #if DEBUG
            if let services = controlledServices(ProcessInfo.processInfo.arguments) { return services }
        #endif
        return NativeCaptureServices(
            onDevice: FoundationModelsCaptureExtractor(), recognizer: VisionCaptureTextRecognizer(),
            transcriber: SpeechCaptureTranscriber())
    }

    #if DEBUG
        /// An isolated UI test gets the exact parser without a model. `-native-test-capture-cloud` adds a
        /// recipient that runs the same parser on the device, so the data review can be tested without a network.
        private static func controlledServices(_ arguments: [String]) -> NativeCaptureServices? {
            guard let store = arguments.firstIndex(of: "-native-test-store"),
                arguments.indices.contains(store + 1), UUID(uuidString: arguments[store + 1]) != nil
            else { return nil }
            let cloud =
                arguments.contains("-native-test-capture-cloud")
                ? NativeCaptureCloudRoute(
                    recipient: .init(name: "Test recipient", payer: "UI test"), reviewsBeforeSending: true,
                    extractor: NativeCaptureRulesExtractor())
                : nil
            return NativeCaptureServices(
                onDevice: NativeCaptureRulesExtractor(), recognizer: VisionCaptureTextRecognizer(),
                transcriber: SpeechCaptureTranscriber(), cloud: cloud)
        }
    #endif
}
