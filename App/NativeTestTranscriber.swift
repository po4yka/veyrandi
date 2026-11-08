#if DEBUG
    import Foundation
    import VeyrandiApplication

    /// A voice source for an isolated UI test. The Simulator has no reliable microphone or speech model, so the test
    /// gives the words and the state. `-native-test-voice <words>` sets the words; `-native-test-voice-denied`
    /// turns the microphone off; `-native-test-voice-download` needs the model until the person downloads it;
    /// `-native-test-voice-interrupt` stops the first recording after the provisional text.
    actor NativeTestTranscriber: NativeCaptureTranscriber {
        private let words: String
        private let denied: Bool
        private var installed: Bool
        private var interrupts: Bool
        private var waiting: CheckedContinuation<Void, Never>?

        init?(_ arguments: [String]) {
            guard let index = arguments.firstIndex(of: "-native-test-voice"), arguments.indices.contains(index + 1)
            else { return nil }
            words = arguments[index + 1]
            denied = arguments.contains("-native-test-voice-denied")
            installed = !arguments.contains("-native-test-voice-download")
            interrupts = arguments.contains("-native-test-voice-interrupt")
        }

        func readiness(localeIdentifier: String) async -> NativeCaptureVoiceReadiness {
            installed ? .ready : .needsDownload
        }

        func microphoneDenied() async -> Bool { denied }

        func install(localeIdentifier: String) async throws { installed = true }

        func transcribe(
            localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
        ) async throws {
            if denied { throw NativeCaptureFailure.microphoneDenied }
            await onEvent(.volatile(words))
            if interrupts {
                interrupts = false
                throw NativeCaptureFailure.audio
            }
            await withTaskCancellationHandler {
                await withCheckedContinuation { waiting = $0 }
            } onCancel: {
                Task { await self.finish() }
            }
            try Task.checkCancellation()
            await onEvent(.final(words))
        }

        func finish() async {
            waiting?.resume(); waiting = nil
        }
    }
#endif
