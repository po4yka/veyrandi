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
        private var tappedInput: AVAudioInputNode?
        private var audioActive = false
        private var analyzerStarted = false
        private var interrupted = false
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
            running = true; stopRequested = false; interrupted = false
            defer { running = false }
            let (module, format) = try await requirements(localeIdentifier: localeIdentifier)
            try Task.checkCancellation()
            guard !stopRequested else { return }
            let (stream, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
            let analyzer = SpeechAnalyzer(modules: [module.module])
            let engine = AVAudioEngine()
            self.analyzer = analyzer; self.engine = engine; inputs = continuation
            defer { stopCapture() }
            let observation = Task { await observeInterruptions() }
            defer { observation.cancel() }
            guard
                try await start(
                    analyzer, engine: engine, format: format, stream: stream, continuation: continuation
                )
            else { return }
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
            if interrupted { throw NativeCaptureFailure.audio }
        }

        private func start(
            _ analyzer: SpeechAnalyzer, engine: AVAudioEngine, format: AVAudioFormat,
            stream: AsyncStream<AnalyzerInput>, continuation: AsyncStream<AnalyzerInput>.Continuation
        ) async throws -> Bool {
            do {
                try await analyzer.prepareToAnalyze(in: format)
                try Task.checkCancellation()
                guard !stopRequested else {
                    if interrupted { throw NativeCaptureFailure.audio }
                    await analyzer.cancelAndFinishNow()
                    return false
                }
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record, mode: .measurement, options: [])
                try session.setActive(true)
                audioActive = true
                let input = engine.inputNode
                try Self.installTap(on: input, format: format, continuation: continuation)
                tappedInput = input
                try engine.start()
                try await analyzer.start(inputSequence: stream)
                analyzerStarted = true
                if stopRequested { await finish() }
                return true
            } catch is CancellationError {
                await analyzer.cancelAndFinishNow()
                throw CancellationError()
            } catch {
                await analyzer.cancelAndFinishNow()
                throw NativeCaptureFailure.audio
            }
        }

        private func observeInterruptions() async {
            for await notification in NotificationCenter.default.notifications(
                named: AVAudioSession.interruptionNotification
            ) {
                guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                    AVAudioSession.InterruptionType(rawValue: rawType) == .began
                else { continue }
                interrupted = true
                await finish()
                return
            }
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
            guard running else { return }
            stopRequested = true
            stopInput()
            guard let analyzer, analyzerStarted else { return }
            analyzerStarted = false
            do {
                try await analyzer.finalizeAndFinishThroughEndOfInput()
            } catch {
                interrupted = true
                await analyzer.cancelAndFinishNow()
            }
        }

        private func stopInput() {
            engine?.stop()
            tappedInput?.removeTap(onBus: 0)
            tappedInput = nil
            inputs?.finish()
            inputs = nil
        }

        private func stopCapture() {
            stopInput()
            engine = nil; analyzer = nil; analyzerStarted = false
            if audioActive {
                audioActive = false
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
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
    extension SpeechCaptureTranscriber {
        /// Nonisolated, so the tap block runs on the audio thread without an actor hop.
        private nonisolated static func installTap(
            on node: AVAudioInputNode, format: AVAudioFormat, continuation: AsyncStream<AnalyzerInput>.Continuation
        ) throws {
            let hardware = node.inputFormat(forBus: 0)
            let input = node.outputFormat(forBus: 0)
            guard hardware.sampleRate > 0, hardware.channelCount > 0,
                input.sampleRate > 0, input.channelCount > 0
            else { throw NativeCaptureFailure.audio }
            // One converter for the recording keeps its filter state across buffers. Only the audio thread uses it.
            let converter = input == format ? nil : AVAudioConverter(from: input, to: format)
            guard input == format || converter != nil else { throw NativeCaptureFailure.audio }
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

    }
#endif
