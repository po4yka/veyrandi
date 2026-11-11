#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The Voice sheet in question mode. It saves nothing and shows no draft review: Ask hands the spoken question
    /// to the same request path as a typed one, so a cloud route still shows its review first.
    struct NativeAskByVoiceSheet: View {
        /// The device route marks heard amounts and dates; a cloud route and hidden mode show plain text.
        let onDevice: Bool
        let ask: (String) -> Void
        /// Closes the sheet so the person can type the question.
        let type: () -> Void
        @Environment(\.nativeCaptureServices) private var services
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .title) private var micSize: CGFloat = 40
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var recorder = NativeCaptureVoiceRecorder()
        @State private var question = ""
        @State private var askDiscard = false
        @FocusState private var editing: Bool

        private var listening: Bool { recorder.state == .listening || recorder.state == .stopping }
        private var trimmed: String { question.trimmingCharacters(in: .whitespacesAndNewlines) }

        var body: some View {
            NavigationStack {
                Form {
                    if !listening && !question.isEmpty { questionSection } else { stageSection }
                }
                .safeAreaInset(edge: .bottom) { dock }
                .navigationTitle(Text.shell("Ask by voice"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if recorder.transcript.isEmpty && question.isEmpty {
                                close()
                            } else {
                                askDiscard = true
                            }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .accessibilityIdentifier("native.analysis.voice.cancel")
                    }
                }
                .confirmationDialog(
                    Text.shell("Discard this text?"), isPresented: $askDiscard, titleVisibility: .visible
                ) {
                    Button(role: .destructive, action: close) { Text.shell("Discard") }
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Keep editing")
                    }
                }
            }
            .interactiveDismissDisabled(!recorder.transcript.isEmpty || !question.isEmpty)
            .task {
                if let transcriber = services?.transcriber { await recorder.check(transcriber, locale: locale) }
            }
            .onDisappear { recorder.cancel() }
            .onChange(of: recorder.state) { _, state in
                if state == .stopped {
                    question = String(recorder.transcript.prefix(NativeConversationRequest.longestQuestion))
                }
            }
            .accessibilityIdentifier("native.analysis.voice")
        }

        private var stageSection: some View {
            Section {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(.fill.tertiary).frame(width: 120, height: 120)
                        if listening {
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
                        Text.shell("Ask about this scope")
                            .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    } else {
                        Text(live).frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("native.analysis.voice.live")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    readinessText
                    if recorder.failure == .microphoneDenied {
                        Text.shell("Microphone access is off. Turn it on in Settings, or type the question.")
                        typeInstead
                    } else if let failure = recorder.failure {
                        NativeCaptureFailureText(failure: .capture(failure))
                    }
                }
            }
        }

        private var questionSection: some View {
            Section {
                TextField(text: $question, prompt: Text.shell("Ask about this scope"), axis: .vertical) {
                    Text.shell("Question")
                }
                .lineLimit(2...6)
                .focused($editing)
                .nativeCaptureMasked(hidden && !editing, text: question)
                .accessibilityIdentifier("native.analysis.voice.question")
            } header: {
                HStack {
                    Text.shell("Question")
                    Spacer()
                    Button {
                        question = ""
                        if let transcriber = services?.transcriber { recorder.start(transcriber, locale: locale) }
                    } label: {
                        Text.shell("Record again")
                    }
                    .font(.body)
                    .textCase(nil)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("native.analysis.voice.again")
                }
            } footer: {
                if let failure = recorder.failure { NativeCaptureFailureText(failure: .capture(failure)) }
            }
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
                    .accessibilityIdentifier("native.analysis.voice.download")
                }
            case .unsupported:
                Text.shell("Voice does not support this language. Type the question instead.")
                typeInstead
            case .ready, nil:
                EmptyView()
            }
        }

        @ViewBuilder private var dock: some View {
            if listening {
                NativeCaptureDock(enabled: recorder.state == .listening, identifier: "native.analysis.voice.stop") {
                    if let transcriber = services?.transcriber { recorder.stop(transcriber) }
                } label: {
                    Label {
                        Text.shell("Stop")
                    } icon: {
                        Image(systemName: "stop.fill")
                    }
                }
            } else if !question.isEmpty {
                NativeCaptureDock(enabled: !trimmed.isEmpty, identifier: "native.analysis.voice.ask") {
                    let text = trimmed
                    dismiss()
                    ask(text)
                } label: {
                    Text.shell("Ask")
                }
            } else {
                NativeCaptureDock(
                    enabled: recorder.readiness == .ready && services != nil && recorder.failure != .microphoneDenied,
                    identifier: "native.analysis.voice.start"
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

    extension NativeAskByVoiceSheet {
        private var typeInstead: some View {
            Button {
                close()
                type()
            } label: {
                Text.shell("Type instead")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.analysis.voice.type")
        }

        private func close() {
            recorder.cancel()
            dismiss()
        }

        /// Final text in the label color and provisional text in the secondary color. On the device route each
        /// heard amount and date word has a neutral mark, as in Voice; hidden mode masks digits and has no marks.
        private var live: AttributedString {
            let finalPart = hidden ? NativeCaptureVoiceInput.masked(recorder.finalText) : recorder.finalText
            let volatilePart = hidden ? NativeCaptureVoiceInput.masked(recorder.volatileText) : recorder.volatileText
            var text = AttributedString(finalPart)
            var provisional = AttributedString(volatilePart)
            provisional.foregroundColor = .secondary
            text.append(provisional)
            guard !hidden, onDevice else { return text }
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
    }
#endif
