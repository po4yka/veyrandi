#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One AI-assisted entry method inside the Add sheet: input, review, and the Saved state.
    struct NativeCaptureFlow: View {
        let session: NativeCaptureSession
        let today: FinancialDate
        /// Opens a draft in the form. The callback runs only after the form has the draft.
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        let back: () -> Void
        let close: () -> Void
        @State private var askLeave = false

        var body: some View {
            content
                .navigationTitle(title)
                .toolbarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden()
                .toolbar {
                    if session.phase != .saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if hasWork { askLeave = true } else { leave() }
                            } label: {
                                Label {
                                    Text.shell("Cancel")
                                } icon: {
                                    Image(systemName: "xmark")
                                }
                            }
                            .disabled(session.saving)
                            .accessibilityIdentifier("native.capture.cancel")
                        }
                    } else {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                close()
                            } label: {
                                Label {
                                    Text.shell("Done")
                                } icon: {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .accessibilityIdentifier("native.capture.done")
                        }
                    }
                }
                .confirmationDialog(
                    Text.shell("Discard this capture?"), isPresented: $askLeave, titleVisibility: .visible
                ) {
                    Button {
                    } label: {
                        Text.shell("Keep editing")
                    }
                    Button(role: .destructive) {
                        leave()
                    } label: {
                        Text.shell("Discard")
                    }
                } message: {
                    if session.savedCount > 0 {
                        Text.shell("The saved records stay saved. The other drafts are discarded.")
                    } else {
                        Text.shell("Nothing from this capture is saved.")
                    }
                }
                .sheet(
                    isPresented: .init(
                        get: { session.envelope != nil }, set: { if !$0 { session.keepOnDevice(run: false) } })
                ) {
                    if let envelope = session.envelope { NativeCaptureSendReview(session: session, envelope: envelope) }
                }
                .task { await session.loadDefaults() }
                .onDisappear { session.cancel() }
        }

        @ViewBuilder private var content: some View {
            switch session.phase {
            case .review:
                NativeCaptureReviewList(session: session, today: today, openForm: openForm)
            case .saved:
                saved
            case .input, .reading, .analyzing:
                switch session.source {
                case .text: NativeCaptureTextInput(session: session, today: today)
                case .voice: NativeCaptureVoiceInput(session: session, today: today)
                case .receipt: NativeCaptureImageInput(session: session, today: today)
                case .document: NativeCaptureFileInput(session: session, today: today)
                }
            }
        }

        private var title: Text {
            switch session.phase {
            case .review: return Text.shell("Review drafts")
            case .saved: return Text.shell("Saved")
            case .input, .reading, .analyzing:
                switch session.source {
                case .text: return Text.shell("Text card")
                case .voice: return Text.shell("Voice")
                case .receipt: return Text.shell("Receipt or photo")
                case .document: return Text.shell("File import")
                }
            }
        }

        private var hasWork: Bool {
            !session.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !session.cards.isEmpty
        }

        private func leave() {
            session.cancel()
            back()
        }

        private var saved: some View {
            ContentUnavailableView {
                Label {
                    if session.savedRecordCount > 0 {
                        Text.shell("Saved \(session.savedRecordCount) records")
                    } else {
                        Text.shell("Saved \(session.savedPlanCount) planned payments")
                    }
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
                .accessibilityIdentifier("native.capture.saved")
            } description: {
                VStack(spacing: 6) {
                    if session.savedRecordCount > 0 {
                        Text.shell("Your records are stored in this space.")
                        if session.savedPlanCount > 0 {
                            Text.shell("Saved \(session.savedPlanCount) planned payments")
                        }
                    }
                    NativeCaptureSaveNotes(session: session)
                }
            } actions: {
                Button {
                    back()
                } label: {
                    Text.shell("Add another")
                }
                .buttonStyle(.actionCapsule)
            }
        }
    }

    /// The data path, stated before analysis: the device route sends nothing; a cloud route names its recipient.
    struct NativeCapturePathCaption: View {
        let session: NativeCaptureSession

        var body: some View {
            if session.route == .cloud, let cloud = session.cloud {
                Label {
                    Text.shell("Your text goes to \(cloud.recipient.name) for analysis.")
                } icon: {
                    Image(systemName: NativeDataPath.cloud.symbol)
                }
                .font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("native.capture.path.cloud")
            } else {
                Label {
                    Text.shell("Analyzed on this iPhone. Nothing is sent.")
                } icon: {
                    Image(systemName: NativeDataPath.device.symbol)
                }
                .font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("native.capture.path.device")
            }
        }
    }

    /// A route choice appears only when the composition provides a cloud route.
    struct NativeCaptureRoutePicker: View {
        @Bindable var session: NativeCaptureSession

        var body: some View {
            if let cloud = session.cloud {
                Picker(selection: $session.route) {
                    Text.shell("On this iPhone").tag(NativeCaptureRouteKind.onDevice)
                    Text(verbatim: cloud.recipient.name).tag(NativeCaptureRouteKind.cloud)
                } label: {
                    Text.shell("Analysis")
                }
                .accessibilityIdentifier("native.capture.route")
            }
        }
    }

    /// The failure line under the input, with the cause and what to do next.
    struct NativeCaptureFailureText: View {
        let failure: NativeCaptureSession.Failure?

        var body: some View {
            if let failure {
                Text.shell(message(failure))
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.capture.failure")
            }
        }

        private func message(_ failure: NativeCaptureSession.Failure) -> LocalizedStringKey {
            switch failure {
            case .noAccount: "Add an account before you save records."
            case .save: "Could not save. The record that failed stays in Drafts. Try again."
            case .planSave: "Could not save the planned payment. Try again."
            case .documentTooLong: "The document has too much text. Use a shorter document, or use the form."
            case .unsaved: "This item could not be saved. Edit it in the form."
            case .capture(let reason): Self.messages[reason] ?? "Analysis did not finish. Nothing was saved. Try again."
            }
        }

        private static var messages: [NativeCaptureFailure: LocalizedStringKey] {
            [
                .empty: "Type or say what you paid first.",
                .tooLong: "The text is too long. Keep it under 600 characters.",
                .unreadable: "No text was found. Try another image or file, or use the form.",
                .locked: "This document is locked. Unlock it, or use the form.",
                .unsupported: "This file type is not supported. Use a PDF, an image, or a text file.",
                .tooLarge: "The file is larger than 10 MB.",
                .camera: "The camera could not scan the document. Try again or choose a photo.",
                .tooManyPages: "Use a document with no more than 10 pages.",
                .microphoneDenied: "Microphone access is off. Turn it on in Settings, or use the Text card.",
                .speechUnsupported: "Voice entry does not support this language. Use the Text card.",
                .speechModelMissing: "The speech model is not on this iPhone yet. Download it, or use the Text card.",
                .audio: "Recording stopped. Your text so far is kept.",
                .cloudKeyRejected: "The provider did not accept the key. Replace it in Settings > AI analysis.",
                .cloudCredit: "The credit of your provider account is used up. Veyrandi did not switch routes.",
                .cloudRateLimited: "The provider is busy. Try again in a minute. Veyrandi did not switch routes.",
                .cloudTimedOut:
                    "The provider did not answer. The text may have been charged. Veyrandi did not switch routes.",
                .cloudOffline:
                    "Connection lost. The text may have been sent. Try again online. Veyrandi did not switch routes.",
                .cloudRefused: "The provider did not return a usable answer. Nothing was saved.",
                .cloudUnavailable: "The model is not available now. Choose another model in Settings > AI analysis.",
                .cloudOverLimit: """
                This request could go over your monthly AI limit. Nothing was sent. Change the limit in \
                Settings > AI analysis.
                """,
                .cloudLimitUnchecked:
                    "This model has no dated price, so your monthly AI limit cannot be checked. Nothing was sent.",
            ]
        }
    }

    extension View {
        /// In hidden mode an unfocused text field shows its digits as dots, as the amount field of the form does.
        func nativeCaptureMasked(_ masked: Bool, text: String) -> some View {
            opacity(masked && !text.isEmpty ? 0 : 1)
                .overlay(alignment: .topLeading) {
                    if masked, !text.isEmpty {
                        Text(verbatim: NativeCaptureVoiceInput.masked(text))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .allowsHitTesting(false)
                    }
                }
        }
    }

    /// Returns to a review that waits while one of its cards is open in the form.
    struct NativeCaptureParkedButton: View {
        let session: NativeCaptureSession
        let resume: () -> Void

        var body: some View {
            Button(action: resume) {
                Label {
                    Text.shell("Back to review drafts (\(session.cards.count))")
                } icon: {
                    Image(systemName: "list.bullet.rectangle")
                }
            }
            .accessibilityIdentifier("native.capture.parked")
        }
    }

    /// A saved record whose image or trip link was not kept. The record itself is saved.
    struct NativeCaptureSaveNotes: View {
        let session: NativeCaptureSession

        var body: some View {
            if session.imageNotKept {
                Text.shell("A record is saved, but its image could not be kept. Add it from the record.")
                    .font(.footnote).accessibilityIdentifier("native.capture.imageNotKept")
            }
            if session.tripLinkPending {
                Text.shell("A record is saved, but its trip link is not saved yet. Open it in Drafts to retry.")
                    .font(.footnote).accessibilityIdentifier("native.capture.tripPending")
            }
        }
    }

    /// The one docked action of an input step.
    struct NativeCaptureDock<Label: View>: View {
        let enabled: Bool
        let identifier: String
        let action: () -> Void
        @ViewBuilder let label: () -> Label

        var body: some View {
            Button(action: action) {
                label().frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(!enabled)
            .padding(.horizontal)
            .padding(.bottom, 8)
            .accessibilityIdentifier(identifier)
        }
    }

    /// The status of reading or analysis, with Cancel.
    struct NativeCaptureProgress: View {
        let session: NativeCaptureSession

        private var bundle: LocalizedStringResource.BundleDescription {
            .atURL(VeyrandiTypography.localizationBundle.bundleURL)
        }

        private var isDocumentRun: Bool { session.source == .receipt || session.source == .document }

        var body: some View {
            if session.phase == .reading || session.phase == .analyzing {
                if isDocumentRun {
                    NativeDocumentRunStatus(
                        label: session.phase == .reading
                            ? LocalizedStringResource("Reading", bundle: bundle)
                            : LocalizedStringResource("Analyzing", bundle: bundle),
                        sweeps: session.source == .document
                    ) { session.cancel() }
                    .accessibilityIdentifier("native.capture.progress")
                } else {
                    orbRow
                }
            }
        }

        private var orbRow: some View {
            Group {
                ThinkingOrbStatusRow(
                    state: session.phase == .reading ? .searching : .weaving,
                    label: session.phase == .reading
                        ? LocalizedStringResource("Reading", bundle: bundle)
                        : LocalizedStringResource(
                            "Analyzing", bundle: bundle)
                ) {
                    session.cancel()
                }
                .accessibilityIdentifier("native.capture.progress")
            }
        }
    }

    /// The status of a document run (receipt, photo, bank file): the readable status and Cancel without the
    /// Thinking Orb. A bank file has no preview, so the scan sweep crosses this row; a receipt shows the sweep
    /// over its image.
    struct NativeDocumentRunStatus: View {
        let label: LocalizedStringResource
        let sweeps: Bool
        let onCancel: () -> Void
        @Environment(\.locale) private var locale

        var body: some View {
            var localized = label
            localized.locale = locale
            return OrbStatusLayout(accessibilitySize: false) {
                Text(localized).font(.body).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("orb.status")
                Button(action: onCancel) {
                    Text("Cancel", bundle: VeyrandiTypography.localizationBundle)
                }
                .buttonStyle(.bordered).controlSize(.large)
                .accessibilityIdentifier("orb.cancel")
            }
            .scanSweep(active: sweeps)
        }
    }
#endif
