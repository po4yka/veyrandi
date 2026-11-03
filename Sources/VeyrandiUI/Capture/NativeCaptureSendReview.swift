#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// Review the data to send: one sentence, what is sent and what stays, the share bar, and the exact text.
    /// Send uses the same payload that this sheet shows. Nothing is sent before Send.
    struct NativeCaptureSendReview: View {
        let session: NativeCaptureSession
        let envelope: NativeCaptureEnvelope
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationStack {
                Form {
                    contents
                    recipient
                }
                .navigationTitle(Text.shell("Review the data to send"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar { cancel }
                .safeAreaInset(edge: .bottom) {
                    NativeCaptureDock(enabled: true, identifier: "native.capture.send") {
                        session.send()
                    } label: {
                        Label {
                            Text.shell("Send to \(envelope.recipient.name)")
                        } icon: {
                            Image(systemName: "arrow.up.forward")
                        }
                    }
                }
            }
            .presentationDetents([.large])
            .interactiveDismissDisabled()
        }

        @ViewBuilder private var contents: some View {
                    Section {
                        Text(sentence).font(.headline)
                            .accessibilityIdentifier("native.capture.send.sentence")
                        shareBar
                    }
                    Section {
                        ForEach(envelope.sent, id: \.self) { item in Text(verbatim: label(item)) }
                    } header: {
                        Text.shell("Sent")
                    }
                    Section {
                        ForEach(envelope.kept, id: \.self) { item in Text(verbatim: label(item)) }
                    } header: {
                        Text.shell("Not sent")
                    }
                    Section {
                        Text(verbatim: hidden ? NativeCaptureVoiceInput.masked(envelope.payload) : envelope.payload)
                            .font(.callout)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("native.capture.send.payload")
                    } header: {
                        Text.shell("Text to send")
                    }
        }

        private var recipient: some View {
                    Section {
                        LabeledContent {
                            Text(verbatim: envelope.recipient.name)
                        } label: {
                            Text.shell("Recipient")
                        }
                        if let model = envelope.recipient.model {
                            LabeledContent {
                                Text(verbatim: model)
                            } label: {
                                Text.shell("Model")
                            }
                        }
                        LabeledContent {
                            if let provider = envelope.recipient.provider {
                                Text.shell("Your \(provider.name) account")
                            } else {
                                Text(verbatim: envelope.recipient.payer)
                            }
                        } label: {
                            Text.shell("Paid by")
                        }
                        if envelope.recipient.provider != nil {
                            NativeAIEstimateText(
                                pricing: envelope.recipient.pricing, inputBytes: envelope.payload.utf8.count,
                                inputTokens: counted)
                            if session.canCountTokens, counted == nil { countButton }
                        }
                        if let note = retention {
                            Text.shell(note).font(.footnote).foregroundStyle(.secondary)
                                .accessibilityIdentifier("native.capture.send.retention")
                        }
                        Button {
                            session.keepOnDevice(run: true)
                        } label: {
                            Text.shell("Analyze on this iPhone instead")
                        }
                        .accessibilityIdentifier("native.capture.send.device")
                    }
        }

        private var counted: Int? {
            if case .counted(let value) = session.tokenCount { return value }
            return nil
        }

        /// The count sends the text to the recipient, so it runs only when the person asks.
        @ViewBuilder private var countButton: some View {
            Button {
                session.countTokens()
            } label: {
                Text.shell("Count the tokens with \(envelope.recipient.name)")
            }
            .disabled(session.tokenCount == .counting)
            .accessibilityIdentifier("native.capture.send.count")
            Group {
                if session.tokenCount == .failed {
                    Text.shell("The tokens could not be counted. You can still send.")
                } else {
                    Text.shell("Counting sends this text to \(envelope.recipient.name) without a model run.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary)
        }

        /// What the provider keeps, as the provider documents it. No zero-retention promise is made.
        private var retention: LocalizedStringKey? {
            switch envelope.recipient.provider {
            case .openAI: "OpenAI does not store the response. It keeps abuse-monitoring logs for up to 30 days."
            case .anthropic:
                envelope.recipient.retainsData
                    ? "Anthropic keeps data of this model for 30 days."
                    : "Anthropic does not train on API data without permission."
            case .openRouter:
                "OpenRouter receives the text and forwards it to an endpoint that keeps no data."
            case nil: nil
            }
        }

        private var cancel: some ToolbarContent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            session.keepOnDevice(run: false)
                        } label: {
                            Label {
                                Text.shell("Cancel")
                            } icon: {
                                Image(systemName: "xmark")
                            }
                        }
                        .accessibilityIdentifier("native.capture.send.cancel")
                    }
        }

        private var text: Localizer { Localizer(locale: locale) }

        private var sentence: String {
            let name = envelope.recipient.name
            let rest = text("Everything else stays on this iPhone.")
            switch envelope.sent.first {
            case .transcript(let count):
                return text("Your transcript, \(count) characters, goes to \(name).") + " " + rest
            case .recognizedText(let count, _):
                return text("The text read from your source, \(count) characters, goes to \(name).") + " " + rest
            default:
                return text("Your text, \(envelope.payload.count) characters, goes to \(name).") + " " + rest
            }
        }

        /// A quantity is an ink fill on a neutral track. Hidden mode keeps it: it shows kinds of data, not money.
        private var shareBar: some View {
            let sent = envelope.sent.count, total = envelope.sent.count + envelope.kept.count
            return VStack(alignment: .leading, spacing: 6) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.fill.tertiary)
                        Capsule().fill(.tint).frame(width: proxy.size.width * envelope.sentShare)
                    }
                }
                .frame(height: 6)
                .accessibilityHidden(true)
                Text.shell("\(sent) of \(total) kinds of data are sent")
                    .font(.footnote).monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }

        private func label(_ item: NativeCaptureEnvelope.Sent) -> String {
            switch item {
            case .text(let count): text("Your text (\(count) characters)")
            case .transcript(let count): text("The transcript (\(count) characters)")
            case .recognizedText(let count, let pages): text("Recognized text (\(count) characters, \(pages) pages)")
            case .categoryNames(let count): text("Names of \(count) categories")
            case .today: text("Today's date")
            case .language: text("The input language")
            }
        }

        private func label(_ item: NativeCaptureEnvelope.Kept) -> String {
            switch item {
            case .audio: text("The recording")
            case .image: text("The image")
            case .file: text("The file")
            case .accounts: text("Accounts")
            case .balances: text("Balances")
            case .otherRecords: text("Other records")
            case .location: text("Location")
            }
        }
    }
#endif
