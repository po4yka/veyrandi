#if os(iOS)
    import AVFAudio
    import Foundation
    import Speech
    public import VeyrandiApplication

    /// On-device speech to text with `SpeechAnalyzer`. Audio stays in memory and is never stored or sent.
    public actor SpeechCaptureTranscriber: NativeCaptureTranscriber {
        private enum Module {
            case transcriber(SpeechTranscriber)
            case dictation(DictationTranscriber)

            var module: any SpeechModule {
                switch self {
                case .transcriber(let value): value
                case .dictation(let value): value
                }
            }
        }

        private var engine: AVAudioEngine?
        private var inputs: AsyncStream<AnalyzerInput>.Continuation?
        private var analyzer: SpeechAnalyzer?
        /// The actor is reentrant across the setup awaits, so these flags guard one recording at a time.
        private var running = false
        private var stopRequested = false

        public init() {}

        public func readiness(localeIdentifier: String) async -> NativeCaptureVoiceReadiness {
            guard let module = await Self.module(for: Locale(identifier: localeIdentifier)) else { return .unsupported }
            switch await AssetInventory.status(forModules: [module.module]) {
            case .installed: return .ready
            case .supported, .downloading: return .needsDownload
            case .unsupported: return .unsupported
            @unknown default: return .unsupported
            }
        }

        public func install(localeIdentifier: String) async throws {
            guard let module = await Self.module(for: Locale(identifier: localeIdentifier)) else {
                throw NativeCaptureFailure.speechUnsupported
            }
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [module.module]) {
                try await request.downloadAndInstall()
            }
        }

        public func transcribe(
            localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
        ) async throws {
            guard !running else { throw NativeCaptureFailure.audio }
            running = true; stopRequested = false
            defer { running = false }
            let (module, format) = try await requirements(localeIdentifier: localeIdentifier)
            let (stream, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
            let analyzer = SpeechAnalyzer(modules: [module.module])
            let engine = AVAudioEngine()
            self.analyzer = analyzer; self.engine = engine; inputs = continuation
            defer { stopCapture() }
            do {
                try await analyzer.prepareToAnalyze(in: format)
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record, mode: .measurement, options: [])
                try session.setActive(true)
                Self.installTap(on: engine.inputNode, format: format, continuation: continuation)
                try engine.start()
                try await analyzer.start(inputSequence: stream)
                // Stop during the setup ends the recording at once.
                if stopRequested { await finish() }
            } catch {
                await analyzer.cancelAndFinishNow()
                throw NativeCaptureFailure.audio
            }
            try await withTaskCancellationHandler {
                switch module {
                case .transcriber(let transcriber):
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        await onEvent(result.isFinal ? .final(text) : .volatile(text))
                    }
                case .dictation(let dictation):
                    for try await result in dictation.results {
                        let text = String(result.text.characters)
                        await onEvent(result.isFinal ? .final(text) : .volatile(text))
                    }
                }
            } onCancel: {
                Task { await analyzer.cancelAndFinishNow() }
            }
            try Task.checkCancellation()
        }

        /// The permission, the module for the language, its installed model, and the analyzer format.
        private func requirements(localeIdentifier: String) async throws -> (Module, AVAudioFormat) {
            guard await Self.microphoneAllowed() else { throw NativeCaptureFailure.microphoneDenied }
            guard let module = await Self.module(for: Locale(identifier: localeIdentifier)) else {
                throw NativeCaptureFailure.speechUnsupported
            }
            guard await readiness(localeIdentifier: localeIdentifier) == .ready else {
                throw NativeCaptureFailure.speechModelMissing
            }
            guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module.module]) else {
                throw NativeCaptureFailure.audio
            }
            return (module, format)
        }

        /// Stops the input and turns the last provisional text into final text.
        public func finish() async {
            guard let analyzer else {
                stopRequested = true
                return
            }
            stopInput()
            try? await analyzer.finalizeAndFinishThroughEndOfInput()
        }

        private func stopInput() {
            engine?.stop()
            engine?.inputNode.removeTap(onBus: 0)
            inputs?.finish()
        }

        private func stopCapture() {
            stopInput()
            engine = nil; inputs = nil; analyzer = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }

        /// Nonisolated, so the tap block runs on the audio thread without an actor hop.
        private nonisolated static func installTap(
            on node: AVAudioInputNode, format: AVAudioFormat, continuation: AsyncStream<AnalyzerInput>.Continuation
        ) {
            let input = node.outputFormat(forBus: 0)
            // One converter for the recording keeps its filter state across buffers. Only the audio thread uses it.
            let converter = input == format ? nil : AVAudioConverter(from: input, to: format)
            node.installTap(onBus: 0, bufferSize: 4096, format: input) { buffer, _ in
                if let converted = try? convert(buffer, to: format, with: converter) {
                    continuation.yield(AnalyzerInput(buffer: converted))
                }
            }
        }

        private nonisolated static func convert(
            _ buffer: AVAudioPCMBuffer, to format: AVAudioFormat, with converter: AVAudioConverter?
        ) throws -> AVAudioPCMBuffer {
            if buffer.format == format { return buffer }
            guard let converter else { throw NativeCaptureFailure.audio }
            // An audio frame ratio, not money.
            let ratio = format.sampleRate / buffer.format.sampleRate
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
            guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
                throw NativeCaptureFailure.audio
            }
            nonisolated(unsafe) var consumed = false
            var error: NSError?
            let status = converter.convert(to: output, error: &error) { _, inputStatus in
                if consumed {
                    inputStatus.pointee = .noDataNow
                    return nil
                }
                consumed = true
                inputStatus.pointee = .haveData
                return buffer
            }
            if status == .error { throw NativeCaptureFailure.audio }
            return output
        }

        public func microphoneDenied() async -> Bool {
            AVAudioApplication.shared.recordPermission == .denied
        }

        private static func microphoneAllowed() async -> Bool {
            switch AVAudioApplication.shared.recordPermission {
            case .granted: return true
            case .denied: return false
            case .undetermined: return await AVAudioApplication.requestRecordPermission()
            @unknown default: return false
            }
        }

        private static func module(for language: Locale) async -> Module? {
            let general =
                SpeechTranscriber.isAvailable
                ? await SpeechTranscriber.supportedLocale(equivalentTo: language) : nil
            if let locale = general {
                return .transcriber(SpeechTranscriber(locale: locale, preset: .progressiveTranscription))
            }
            if let locale = await DictationTranscriber.supportedLocale(equivalentTo: language) {
                return .dictation(DictationTranscriber(locale: locale, preset: .progressiveShortDictation))
            }
            return nil
        }
    }
#endif
