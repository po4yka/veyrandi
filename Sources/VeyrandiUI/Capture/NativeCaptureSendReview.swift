#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCaptureSendReview: View {
        let session: NativeCaptureSession
        let envelope: NativeCaptureEnvelope
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        var body: some View {
            NavigationStack {
                LumenForm {
                    contents
                    recipient
                }
                .lumenSheetTitle("Review the data to send")
                .toolbar { cancel }
                .safeAreaInset(edge: .bottom) {
                    NativeCaptureDock(enabled: true, identifier: "native.capture.send") {
                        session.send(envelope)
                    } label: {
                        Label {
                            Text.shell("Send to \(envelope.recipient.name)")
                        } icon: {
                            Image(systemName: NativeDataPath.cloud.symbol)
                        }
                    }
                }
            }
            .presentationDetents([.large])
            .interactiveDismissDisabled()
        }

        @ViewBuilder private var contents: some View {
            Section {
                if session.failure == .capture(.cloudCredentialChanged) {
                    NativeCaptureFailureText(failure: session.failure)
                }
                Text(sentence).font(Font.allo(.body, weight: .medium))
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
                Text(verbatim: hidden ? NativeRecordLine.masked(envelope.payload) : envelope.payload)
                    .font(Font.allo(.subheadline))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("native.capture.send.payload")
            } header: {
                Text.shell("Text to send")
            }
        }

        private var recipient: some View {
            Section {
                LabeledContent {
                    Text(verbatim: envelope.recipient.name).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Recipient")
                }
                credentialRow
                if let model = envelope.recipient.model {
                    LabeledContent {
                        Text(verbatim: model).foregroundStyle(Lumen.secondaryInk)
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
                if let provider = envelope.recipient.provider {
                    NativeAIRetentionNote(provider: provider, retainsData: envelope.recipient.retainsData)
                        .accessibilityIdentifier("native.capture.send.retention")
                }
                Button {
                    session.keepOnDevice(run: true)
                } label: {
                    Text.shell("Analyze on this device instead")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.capture.send.device")
            }
        }

        @ViewBuilder private var credentialRow: some View {
            if let credential = envelope.recipient.credential {
                LabeledContent {
                    Text(verbatim: hidden ? "••••" : "••••" + credential.suffix)
                } label: {
                    Text.shell("API key")
                }
            }
        }

        private var counted: Int? {
            if case .counted(let value) = session.tokenCount { return value }
            return nil
        }

        @ViewBuilder private var countButton: some View {
            Button {
                session.countTokens(envelope)
            } label: {
                Text.shell("Count the tokens with \(envelope.recipient.name)")
            }
            .buttonStyle(.actionCapsule)
            .disabled(session.tokenCount == .counting)
            .accessibilityIdentifier("native.capture.send.count")
            Group {
                if session.tokenCount == .failed {
                    Text.shell("The tokens could not be counted. You can still send.")
                } else {
                    Text.shell("Counting sends this text to \(envelope.recipient.name) without a model run.")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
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
            let rest = text("Everything else stays on this device.")
            switch envelope.sent.first {
            case .transcript(let count):
                return text("Your transcript, \(count) characters, goes to \(name).") + " " + rest
            case .recognizedText(let count, _):
                return text("The text read from your source, \(count) characters, goes to \(name).") + " " + rest
            default:
                return text("Your text, \(envelope.payload.count) characters, goes to \(name).") + " " + rest
            }
        }

        private var shareBar: some View {
            let sent = envelope.sent.count, total = envelope.sent.count + envelope.kept.count
            return VStack(alignment: .leading, spacing: 6) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.fill.tertiary)
                        Capsule().fill(Lumen.tint(palette)).frame(width: proxy.size.width * envelope.sentShare)
                    }
                }
                .frame(height: 6)
                .accessibilityHidden(true)
                Text.shell("\(sent) of \(total) kinds of data are sent")
                    .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            }
            .accessibilityElement(children: .combine)
        }

        private func label(_ item: NativeCaptureEnvelope.Sent) -> String {
            switch item {
            case .text(let count): text("Your text (\(count) characters)")
            case .transcript(let count): text("The transcript (\(count) characters)")
            case .recognizedText(let count, let pages): text("Recognized text (\(count) characters, \(pages) pages)")
            case .categoryNames(let count): text("Names of \(count) categories")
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
