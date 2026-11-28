# Speech API for voice entry

Facts come from the Speech and AVFAudio interfaces of the Xcode 27.0 iOS 27.0
Simulator SDK and from Apple's Speech documentation, read on 2026-10-12. Each
snippet typechecks for `arm64-apple-ios26.0-simulator` and
`arm64-apple-ios27.0-simulator` with the project settings: Swift 6 language
mode, warnings as errors, and the upcoming features in `Package.swift`. The
deployment floor is iOS 27.0, so APIs marked iOS 27 need no `#available`.

## Types

| Type | Role | Availability |
| --- | --- | --- |
| `SpeechAnalyzer` | An actor that runs one analysis session over an input sequence or a file | iOS 26 |
| `SpeechTranscriber` | General speech-to-text module; `isAvailable` tells if the device has its models | iOS 26 |
| `DictationTranscriber` | Module with the system dictation models; works on older devices and other locales | iOS 26 |
| `SpeechDetector` | Voice activity module | iOS 26 |
| `AssetInventory` | Model status, installation, and locale reservations (`maximumReservedLocales`) | iOS 26 |
| `AnalyzerInput` | One audio buffer in the analyzer format | iOS 26 |
| `AnalysisContext` | Contextual strings, for example the space's payee names | iOS 26 |
| `AnalyzerInputConverter`, `CaptureInputSequenceProvider`, `AssetInputSequenceProvider` | Format conversion and input sequences from a capture device or an asset | iOS 27 only |

`AnalyzerInput.buffer` is deprecated in iOS 27; do not read it back. Read
`bufferStartTime` (iOS 26), `bufferFormat`, and `bufferDuration` (iOS 27)
instead. iOS 27 also adds `AnalyzerInput(buffer:)` for a `CMReadySampleBuffer`.

## Module per language

Resolve the module and the locale at run time. On the macOS 27 host on
2026-10-12, `SpeechTranscriber.supportedLocales` had 45 locales with nine English
ones and no Russian one; `DictationTranscriber.supportedLocales` had 54 with
`ru_RU`. `supportedLocale(equivalentTo:)` mapped `ru` and `ru_RU` to `nil` for
`SpeechTranscriber` and to `ru_RU` for `DictationTranscriber`. iOS devices were
not checked.

```swift
enum VoiceModule {
    case transcriber(SpeechTranscriber)
    case dictation(DictationTranscriber)

    var module: any SpeechModule {
        switch self {
        case .transcriber(let module): module
        case .dictation(let module): module
        }
    }
}

func voiceModule(for language: Locale) async -> VoiceModule? {
    if SpeechTranscriber.isAvailable,
       let locale = await SpeechTranscriber.supportedLocale(equivalentTo: language) {
        return .transcriber(SpeechTranscriber(locale: locale, preset: .progressiveTranscription))
    }
    if let locale = await DictationTranscriber.supportedLocale(equivalentTo: language) {
        return .dictation(DictationTranscriber(locale: locale, preset: .progressiveShortDictation))
    }
    return nil
}
```

The entry language is the language that the person selects for voice entry. Do
not take it from the region or the currency. `nil` is the unsupported-language
state.

The `progressive` presets report volatile results. Each result has `text`
(an `AttributedString`), `range`, and `isFinal`. Show volatile text as
provisional and replace it; keep only final results for the transcript.

## Models

```swift
enum ModelReadiness: Equatable { case unsupported, needsDownload, downloading, installed }

func readiness(of module: any SpeechModule) async -> ModelReadiness {
    switch await AssetInventory.status(forModules: [module]) {
    case .unsupported: .unsupported
    case .supported: .needsDownload
    case .downloading: .downloading
    case .installed: .installed
    @unknown default: .unsupported
    }
}

func installModel(for module: any SpeechModule) async throws {
    if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
        try await request.downloadAndInstall()
    }
}
```

The status depends on the module configuration, not only on the locale: check it
with the module that you will use. The request reserves the locale if needed; an
app has a small number of reservations. Release a locale with
`AssetInventory.release(reservedLocale:)` when the person removes that language.
The request has a `progress` for a progress view. A download needs a network;
offline, keep the Text card and the form available.

## Permission and audio session

```swift
func microphoneAllowed() async -> Bool {
    switch AVAudioApplication.shared.recordPermission {
    case .granted: return true
    case .denied: return false
    case .undetermined: return await AVAudioApplication.requestRecordPermission()
    @unknown default: return false
    }
}

func activateRecording() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.record, mode: .measurement, options: [])
    try session.setActive(true)
}

func deactivateRecording() throws {
    try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
}
```

Ask for the microphone when the person starts the first recording, not at
launch. The prompt shows `NSMicrophoneUsageDescription`; localize it in
`App/InfoPlist.xcstrings`.

## Capture and conversion on iOS 26.0

`SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:)` gives the format.
The input node format is usually different, so convert each buffer. On iOS 26
use one `AVAudioConverter` for the whole recording; `AnalyzerInputConverter` exists only on iOS 27.

`AVAudioNode.installTap(onBus:bufferSize:format:block:)` is deprecated in iOS 27
(`AVAudioNode.h`). Its replacement is refined for Swift and has no Swift wrapper.
Use the tap only on the iOS 26 path, and use `CaptureInputSequenceProvider` on
iOS 27 (see [iOS 27 additions](#ios-27-additions)). The iOS 26 functions below
have `@available(iOS, deprecated: 27)`, so they compile without warnings at both
deployment targets, and the compiler shows each caller to remove when the floor
moves to iOS 27.

```swift
enum ConversionError: Error { case noConverter, noBuffer, failed }

/// One converter for the whole recording: it keeps frames between calls. The tap calls it
/// one buffer at a time, so it needs no lock.
final class RecordingConverter: @unchecked Sendable {
    private let converter: AVAudioConverter
    private let source: AVAudioFormat
    private let target: AVAudioFormat

    init(from source: AVAudioFormat, to target: AVAudioFormat) throws {
        guard let converter = AVAudioConverter(from: source, to: target) else { throw ConversionError.noConverter }
        self.converter = converter
        self.source = source
        self.target = target
    }

    func convert(_ buffer: AVAudioPCMBuffer) throws -> AVAudioPCMBuffer {
        if source == target { return buffer }
        let ratio = target.sampleRate / source.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
        guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { throw ConversionError.noBuffer }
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
        if status == .error { throw error ?? ConversionError.failed }
        return output
    }
}
```

`Double` here is an audio frame ratio, not money.

## Analyzer lifecycle

One owner, a `@MainActor` voice session, holds the engine, the stream continuation,
and the analyzer for one recording. It creates one `RecordingConverter` for each
recording. Start and stop are two methods of that owner, so `stopOnDone()` needs no
arguments:

```swift
enum CaptureError: Error { case noAudioFormat }

@available(iOS, deprecated: 27, message: "Use CaptureInputSequenceProvider")
@MainActor
final class VoiceSession {
    private let engine = AVAudioEngine()
    private var continuation: AsyncStream<AnalyzerInput>.Continuation?
    private var analyzer: SpeechAnalyzer?

    func liveTranscript(
        with transcriber: SpeechTranscriber,
        onText: @escaping @Sendable (_ text: String, _ isFinal: Bool) async -> Void
    ) async throws {
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw CaptureError.noAudioFormat
        }
        let (inputs, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.prepareToAnalyze(in: format)

        // Activate the session before the input node reports its format.
        try activateRecording()
        self.continuation = continuation
        self.analyzer = analyzer
        let node = engine.inputNode
        // One cleanup for every exit: normal end, a thrown error, and cancellation.
        // It is in place before the first call that can throw after activation.
        defer {
            engine.stop()
            node.removeTap(onBus: 0)
            continuation.finish()
            self.continuation = nil
            self.analyzer = nil
            try? deactivateRecording()
        }
        let converter = try RecordingConverter(from: node.outputFormat(forBus: 0), to: format)
        Self.installTap(on: node, converter: converter, continuation: continuation)
        try engine.start()
        try await analyzer.start(inputSequence: inputs)

        try await withTaskCancellationHandler {
            for try await result in transcriber.results {
                await onText(String(result.text.characters), result.isFinal)
            }
        } onCancel: {
            Task { await analyzer.cancelAndFinishNow() }
        }
    }

    /// The engine calls the tap on its audio thread. A closure that a `@MainActor` method
    /// makes is isolated to the main actor and traps on that thread, so a nonisolated
    /// function makes the closure (as `SpeechCaptureTranscriber` does).
    private nonisolated static func installTap(
        on node: AVAudioInputNode,
        converter: RecordingConverter,
        continuation: AsyncStream<AnalyzerInput>.Continuation
    ) {
        node.installTap(onBus: 0, bufferSize: 4096, format: node.outputFormat(forBus: 0)) { buffer, _ in
            if let converted = try? converter.convert(buffer) {
                continuation.yield(AnalyzerInput(buffer: converted))
            }
        }
    }

    /// Done stops the input and finalizes, so the last volatile text becomes final.
    func stopOnDone() async throws {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        continuation?.finish()
        try await analyzer?.finalizeAndFinishThroughEndOfInput()
    }
}
```

- Finishing the input stream alone does not finish the session; call a
  `finalizeAndFinish` method.
- Cancel (the task, the sheet, a scene change) calls `cancelAndFinishNow()`:
  no final text, nothing saved.
- The snippet drops a buffer that fails to convert. In the app, the owner counts
  conversion failures; a failure ends the recording with an error state.
- For `DictationTranscriber`, read `dictation.results` in the same way.

## Interruptions

`AVAudioSession.interruptionNotification`, `InterruptionType`, and their keys are
deprecated in iOS 27 (`AVAudioSessionTypes.h`). On iOS 27, observe
`.didBecomeInactive` and stop when `deactivationResult` is `.systemInterruption`.
Keep the iOS 26 observer in the `else` branch of `if #available(iOS 27, *)`.

```swift
@available(iOS, deprecated: 27, message: "Use AVAudioSession.didBecomeInactive")
func watchInterruptions(stop: @escaping @Sendable () async -> Void) async {
    for await note in NotificationCenter.default.notifications(named: AVAudioSession.interruptionNotification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: raw) == .began else { continue }
        await stop()
    }
}

@available(iOS 27, *)
@MainActor
func watchDeactivation(stop: @escaping @MainActor () -> Void) -> NotificationCenter.ObservationToken {
    NotificationCenter.default.addObserver(of: AVAudioSession.sharedInstance(), for: .didBecomeInactive) { message in
        if case .systemInterruption = message.deactivationResult { stop() }
    }
}
```

Keep the token while the recording runs. Stop only on `.began` or
`.systemInterruption`. The end of an interruption (`.ended`, or
`.resumptionRecommendation` on iOS 27) does not restart capture. A call, Siri, or
another recording app ends the recording. Keep the final text so far for editing.
Do not restart capture without a new tap or provider.

## Context

```swift
func context(payees: [String]) -> AnalysisContext {
    let context = AnalysisContext()
    context.contextualStrings[.general] = payees
    return context
}
```

Contextual strings can help names of payees and accounts. They are personal data:
build them in memory for one session only. Set them with `setContext(_:)` before
`start(inputSequence:)`, or pass `analysisContext:` to an initializer that takes the
input.

## Files

`SpeechAnalyzer.analyzeSequence(from:)` reads an `AVAudioFile`. Tests use it with
synthetic fixtures:

```swift
func finalTranscript(of url: URL, with transcriber: SpeechTranscriber) async throws -> String {
    let file = try AVAudioFile(forReading: url)
    let analyzer = SpeechAnalyzer(modules: [transcriber])
    async let text: String = transcriber.results.reduce(into: "") { partial, result in
        if result.isFinal { partial += String(result.text.characters) }
    }
    if let end = try await analyzer.analyzeSequence(from: file) {
        try await analyzer.finalizeAndFinish(through: end)
    } else {
        await analyzer.cancelAndFinishNow()
    }
    return try await text
}
```

## iOS 27 additions

On iOS 27, `CaptureInputSequenceProvider` reads the microphone and gives inputs
in the analyzer format. It replaces the tap and the conversion. Call it in the
`if #available(iOS 27, *)` branch; keep the iOS 26 path in the `else` branch
until the deployment floor changes.

```swift
enum MicrophoneError: Error { case notFound }

@available(iOS 27, *)
@concurrent
func liveTranscriptFromCapture(
    with transcriber: SpeechTranscriber,
    onText: @escaping @Sendable (_ text: String, _ isFinal: Bool) async -> Void
) async throws {
    guard let microphone = AVCaptureDevice.default(for: .audio) else { throw MicrophoneError.notFound }
    let provider = try await CaptureInputSequenceProvider.providerWithSession(
        from: microphone, compatibleWith: [transcriber])
    let analyzer = SpeechAnalyzer(modules: [transcriber])
    // Keep the record session from activateRecording().
    provider.captureSession.automaticallyConfiguresApplicationAudioSession = false
    try activateRecording()
    // startRunning() blocks; @concurrent keeps it off the caller's actor.
    provider.captureSession.startRunning()
    defer {
        provider.captureSession.stopRunning()
        try? deactivateRecording()
    }
    try await analyzer.start(inputSequence: provider.analyzerInputs)

    try await withTaskCancellationHandler {
        for try await result in transcriber.results {
            await onText(String(result.text.characters), result.isFinal)
        }
    } onCancel: {
        Task { await analyzer.cancelAndFinishNow() }
    }
}

@available(iOS 27, *)
func isAudioSystemFailure(_ error: any Error) -> Bool {
    (error as? SFSpeechError)?.code == .cannotConfigureAudioSystem
}
```

- Without `@concurrent`, a nonisolated async function runs on the caller's
  actor (`NonisolatedNonsendingByDefault`), and `startRunning()` blocks the main
  actor.
- `SFSpeechError.Code.cannotConfigureAudioSystem` (iOS 27) is the capture error
  state, the same as a failed `engine.start()` on iOS 26.
- Done stops the capture session and calls `finalizeAndFinishThroughEndOfInput()`.
  It is not verified that `analyzerInputs` ends when the session stops. Test Done
  on a device; if the call waits, use `finalizeAndFinish(through:)` with the
  last input time.

`AnalyzerInputConverter` (iOS 27) converts buffers from other sources, for
example a file or a player. It keeps frames between calls: create one converter
for each recording, and yield `flush()` before
`finalizeAndFinishThroughEndOfInput()`.

```swift
@available(iOS 27, *)
func yieldInputs(
    from buffers: [AVAudioPCMBuffer],
    to continuation: AsyncStream<AnalyzerInput>.Continuation,
    modules: [any SpeechModule]
) async throws {
    // One converter for the whole recording: it keeps frames between calls.
    let converter = try await AnalyzerInputConverter.converter(compatibleWith: modules)
    for buffer in buffers {
        for input in try converter.convert(buffer, at: nil) { continuation.yield(input) }
    }
    // Yield the frames that the converter still holds, then finish the input.
    for input in try converter.flush() { continuation.yield(input) }
    continuation.finish()
}
```

## Legacy route

```swift
func onDeviceRequest(for locale: Locale) -> SFSpeechAudioBufferRecognitionRequest? {
    guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.supportsOnDeviceRecognition else {
        return nil
    }
    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    return request
}
```

`SFSpeechRecognizer` needs `SFSpeechRecognizer.requestAuthorization` and
`NSSpeechRecognitionUsageDescription`. Apple's article states: if the key is not
present, "your app will crash when it attempts to request authorization or use the APIs of the Speech framework". Use this route only when the Speech analyzer has no
module for the language and only on device. A route that sends audio to Apple
needs an F-076 decision.

## Sources

- [SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- [SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber)
- [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber)
- [AssetInventory](https://developer.apple.com/documentation/speech/assetinventory)
- [Asking permission to use speech recognition](https://developer.apple.com/documentation/speech/asking-permission-to-use-speech-recognition)
