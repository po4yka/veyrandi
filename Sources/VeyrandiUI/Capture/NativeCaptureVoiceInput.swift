#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One recording. Audio stays in the transcriber; only the text reaches this model.
    @MainActor @Observable
    final class NativeCaptureVoiceRecorder {
        enum State: Hashable { case idle, listening, stopping, stopped }
        private(set) var state = State.idle
        private(set) var finalText = ""
        private(set) var volatileText = ""
        private(set) var startedAt: Date?
        private(set) var failure: NativeCaptureFailure?
        private(set) var readiness: NativeCaptureVoiceReadiness?
        private(set) var downloading = false
        /// The level of the listening orb: it rises with each new word of the transcript.
        private(set) var voice = OrbVoiceLevel()
        @ObservationIgnored private var heardWords = 0
        @ObservationIgnored private var task: Task<Void, Never>?

        var transcript: String { (finalText + volatileText).trimmingCharacters(in: .whitespaces) }

        func check(_ transcriber: any NativeCaptureTranscriber, locale: Locale) async {
            readiness = await transcriber.readiness(localeIdentifier: locale.identifier)
        }

        /// The model download comes from Apple's servers. It starts only after the person asks.
        func download(_ transcriber: any NativeCaptureTranscriber, locale: Locale) async {
            downloading = true
            defer { downloading = false }
            do { try await transcriber.install(localeIdentifier: locale.identifier) } catch {
                failure = .speechModelMissing
            }
            await check(transcriber, locale: locale)
        }

        func start(_ transcriber: any NativeCaptureTranscriber, locale: Locale) {
            task?.cancel()
            finalText = ""; volatileText = ""; failure = nil
            voice = OrbVoiceLevel(); heardWords = 0
            state = .listening; startedAt = Date()
            task = Task { [weak self] in
                do {
                    try await transcriber.transcribe(localeIdentifier: locale.identifier) { event in
                        await self?.apply(event)
                    }
                    self?.finishRecording(nil)
                } catch is CancellationError {
                    self?.finishRecording(.cancelled)
                } catch {
                    self?.finishRecording(error as? NativeCaptureFailure ?? .audio)
                }
            }
        }

        func stop(_ transcriber: any NativeCaptureTranscriber) {
            guard state == .listening else { return }
            state = .stopping
            Task { await transcriber.finish() }
        }

        /// Cancel ends the recording without final text and saves nothing.
        func cancel() {
            task?.cancel(); task = nil
        }

        private func apply(_ event: NativeCaptureTranscriptEvent) {
            switch event {
            case .volatile(let text): volatileText = text
            case .final(let text):
                finalText += text
                volatileText = ""
            }
            let words = OrbVoiceLevel.wordCount(transcript)
            if words > heardWords { voice.heard(at: Date()) }
            heardWords = words
        }

        private func finishRecording(_ failure: NativeCaptureFailure?) {
            // The final text so far stays for editing after an interruption.
            finalText += volatileText
            volatileText = ""
            if failure != .cancelled { self.failure = failure }
            state = .stopped; startedAt = nil; task = nil
        }
    }

    /// Voice: a stage, live captions with heard marks on the device route, then the editable transcript.
    struct NativeCaptureVoiceInput: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        @Environment(\.nativeCaptureServices) private var services
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .title) private var micSize: CGFloat = 40
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var recorder = NativeCaptureVoiceRecorder()
        /// The last recording was longer than the text limit, so its end is not in the transcript.
        @State private var cut = false
        @FocusState private var editing: Bool

        var body: some View {
            Form {
                if showsTranscript {
                    transcriptSection
                } else {
                    stageSection
                }
                NativeCaptureRoutePicker(session: session)
                NativeCaptureProgress(session: session)
            }
            .safeAreaInset(edge: .bottom) { dock }
            .task {
                if let transcriber = services?.transcriber { await recorder.check(transcriber, locale: locale) }
            }
            .onDisappear { recorder.cancel() }
            .onChange(of: recorder.state) { _, state in
                // A recording that gave no words, or that did not start, keeps the earlier text.
                if state == .stopped, !recorder.transcript.isEmpty {
                    cut = recorder.transcript.count > NativeCaptureInput.textLimit
                    session.text = String(recorder.transcript.prefix(NativeCaptureInput.textLimit))
                }
            }
        }

        /// The transcript stays after the review too, because the session keeps the text.
        private var showsTranscript: Bool {
            recorder.state != .listening && recorder.state != .stopping && !session.text.isEmpty
        }

        private var stageSection: some View {
            Section {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(.fill.tertiary).frame(width: 120, height: 120)
                        if recorder.state == .listening || recorder.state == .stopping {
                            ThinkingOrb(
                                state: .listening, size: .regular, isActive: !reduceMotion, voice: recorder.voice)
                        } else {
                            Image(systemName: "mic").font(.system(size: micSize)).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityHidden(true)
                    if let started = recorder.startedAt {
                        TimelineView(.periodic(from: started, by: 1)) { context in
                            let seconds = Duration.seconds(context.date.timeIntervalSince(started).rounded(.down))
                            Text(seconds, format: .time(pattern: .minuteSecond))
                                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                    if recorder.transcript.isEmpty {
                        Text.shell("Say what you paid, when, and how much")
                            .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    } else {
                        Text(live).frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("native.capture.voice.live")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    readinessText
                    NativeCapturePathCaption(session: session)
                    if let failure = recorder.failure { NativeCaptureFailureText(failure: .capture(failure)) }
                    NativeCaptureFailureText(failure: session.failure)
                }
            }
        }

        private var transcriptSection: some View {
            Section {
                TextField(
                    text: Binding(
                        get: { session.text },
                        set: { session.text = String($0.prefix(NativeCaptureInput.textLimit)) }),
                    axis: .vertical
                ) {
                    Text.shell("Transcript")
                }
                .lineLimit(3...10)
                .focused($editing)
                .nativeCaptureMasked(hidden && !editing, text: session.text)
                .accessibilityIdentifier("native.capture.voice.transcript")
            } header: {
                HStack {
                    Text.shell("Transcript")
                    Spacer()
                    Button {
                        if let transcriber = services?.transcriber { recorder.start(transcriber, locale: locale) }
                    } label: {
                        Text.shell("Record again")
                    }
                    .font(.body)
                    .textCase(nil)
                    .frame(minHeight: 44)
                    .disabled(session.busy)
                    .accessibilityIdentifier("native.capture.voice.again")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if cut {
                        Text.shell("The recording was longer than 600 characters. The end was not kept.")
                            .accessibilityIdentifier("native.capture.voice.cut")
                    }
                    if let saves = savesTo {
                        Text.shell("Saves to \(saves)").accessibilityIdentifier("native.capture.voice.savesTo")
                    }
                    NativeCapturePathCaption(session: session)
                    if let failure = recorder.failure { NativeCaptureFailureText(failure: .capture(failure)) }
                    NativeCaptureFailureText(failure: session.failure)
                }
            }
        }

        /// The account that the drafts of this transcript save to.
        private var savesTo: String? {
            guard let unit = session.unit, let book = session.ledger.book else { return nil }
            return try? NativeAccountUnitLabel.text(
                for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale)
        }

        @ViewBuilder private var readinessText: some View {
            switch recorder.readiness {
            case .needsDownload:
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(
                        "The speech model for this language is not on this iPhone. The download comes from Apple.")
                    Button {
                        if let transcriber = services?.transcriber {
                            Task { await recorder.download(transcriber, locale: locale) }
                        }
                    } label: {
                        Text.shell("Download speech model")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(recorder.downloading)
                    .accessibilityIdentifier("native.capture.voice.download")
                }
            case .unsupported:
                Text.shell("Voice entry does not support this language. Use the Text card.")
            case .ready, nil:
                EmptyView()
            }
        }

        @ViewBuilder private var dock: some View {
            if recorder.state == .listening || recorder.state == .stopping {
                NativeCaptureDock(enabled: recorder.state == .listening, identifier: "native.capture.voice.stop") {
                    if let transcriber = services?.transcriber { recorder.stop(transcriber) }
                } label: {
                    Label {
                        Text.shell("Stop")
                    } icon: {
                        Image(systemName: "stop.fill")
                    }
                }
            } else if showsTranscript {
                NativeCaptureDock(
                    enabled: !session.busy && !session.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    identifier: "native.capture.analyze"
                ) {
                    session.analyze(today: today, locale: locale)
                } label: {
                    Text.shell("Analyze · \(NativeCaptureParser.heardAmountCount(in: session.text)) heard")
                }
            } else {
                NativeCaptureDock(
                    enabled: recorder.readiness == .ready && services != nil, identifier: "native.capture.voice.start"
                ) {
                    if let transcriber = services?.transcriber { recorder.start(transcriber, locale: locale) }
                } label: {
                    Label {
                        Text.shell("Start")
                    } icon: {
                        Image(systemName: "mic.fill")
                    }
                }
            }
        }

    }

    extension NativeCaptureVoiceInput {
        /// Final text in the label color and provisional text in the secondary color. On the device route each
        /// candidate amount and date word has a neutral mark; a cloud route and hidden mode show plain text.
        private var live: AttributedString {
            let finalPart = hidden ? Self.masked(recorder.finalText) : recorder.finalText
            let volatilePart = hidden ? Self.masked(recorder.volatileText) : recorder.volatileText
            var text = AttributedString(finalPart)
            var provisional = AttributedString(volatilePart)
            provisional.foregroundColor = .secondary
            text.append(provisional)
            guard !hidden, session.route == .onDevice else { return text }
            let plain = finalPart + volatilePart
            for range in NativeCaptureParser.heardRanges(in: plain) {
                let lower = plain.distance(from: plain.startIndex, to: range.lowerBound)
                let length = plain.distance(from: range.lowerBound, to: range.upperBound)
                let start = text.index(text.startIndex, offsetByCharacters: lower)
                let end = text.index(start, offsetByCharacters: length)
                text[start..<end].backgroundColor = Color(uiColor: .tertiarySystemFill)
            }
            return text
        }

        nonisolated static func masked(_ text: String) -> String {
            String(text.map { $0.isNumber ? "•" : $0 })
        }
    }
#endif
