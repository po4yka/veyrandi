#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCaptureFailureText: View {
        let failure: NativeCaptureSession.Failure?

        var body: some View {
            if let failure {
                Text.shell(message(failure))
                    .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.capture.failure")
            }
        }

        private func message(_ failure: NativeCaptureSession.Failure) -> LocalizedStringKey {
            switch failure {
            case .noAccount: "Choose an account"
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
                .tooLong: "Use 600 characters or fewer.",
                .unreadable: "No text was found. Try another image or file, or use the form.",
                .locked: "This document is locked. Unlock it, or use the form.",
                .unsupported: "This file type is not supported. Use a PDF, an image, or a text file.",
                .tooLarge: "The file is larger than 10 MB.",
                .camera: "The camera could not scan the document. Try again or choose a photo.",
                .tooManyPages: "Use a document with no more than 10 pages.",
                .microphoneDenied: "Microphone access is off. Turn it on in Settings, or use the Text card.",
                .speechUnsupported: "Voice entry does not support this language. Use the Text card.",
                .speechModelMissing: "The speech model is not on this device yet. Download it, or use the Text card.",
                .audio: "Recording stopped. Your text so far is kept.",
                .cloudCredentialChanged: "The AI route changed after the review. Review the request again.",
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

    struct NativeCaptureFormFallback: View {
        let session: NativeCaptureSession
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        @Environment(\.locale) private var locale

        var body: some View {
            if session.failure == .capture(.unreadable), !session.busy {
                Section {
                    Button {
                        var draft = NativeEntryDraft(
                            spaceID: session.spaceID, date: today, inputLocaleIdentifier: locale.identifier)
                        draft.source = session.unit.map { .init(spaceID: session.spaceID, id: $0.id) }
                        openForm(draft) {}
                    } label: {
                        Text.shell("Enter it in the form")
                    }
                    .accessibilityIdentifier("native.capture.form")
                }
            }
        }
    }

    extension View {
        func nativeCaptureMasked(_ masked: Bool, text: String) -> some View {
            opacity(masked && !text.isEmpty ? 0 : 1)
                .overlay(alignment: .topLeading) {
                    if masked, !text.isEmpty {
                        Text(verbatim: NativeRecordLine.masked(text))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .allowsHitTesting(false)
                    }
                }
        }
    }

    struct NativeCaptureParkedButton: View {
        let session: NativeCaptureSession
        let resume: () -> Void

        var body: some View {
            Button(action: resume) {
                Label {
                    Text.shell("Back to review drafts (\(session.cards.count + session.notUnderstood.count))")
                } icon: {
                    Image(systemName: "list.bullet.rectangle")
                }
            }
            .accessibilityIdentifier("native.capture.parked")
        }
    }

    struct NativeParkedCaptureDiscard: ViewModifier {
        @Binding var isPresented: Bool
        let review: () -> Void
        let discard: () -> Void

        func body(content: Content) -> some View {
            content.confirmationDialog(
                Text.shell("Discard this capture?"), isPresented: $isPresented, titleVisibility: .visible
            ) {
                Button(action: review) { Text.shell("Review drafts") }
                Button(role: .destructive, action: discard) { Text.shell("Discard") }
            } message: {
                Text.shell("The saved records stay saved. The other drafts are discarded.")
            }
        }
    }

    struct NativeCaptureSaveNotes: View {
        let session: NativeCaptureSession

        var body: some View {
            if session.imageNotKept {
                Text.shell("A record is saved, but its image could not be kept. Add it from the record.")
                    .font(Font.allo(.footnote)).accessibilityIdentifier("native.capture.imageNotKept")
            }
            if session.tripLinkPending {
                Text.shell("A record is saved, but its trip link is not saved yet. Open it in Drafts to retry.")
                    .font(Font.allo(.footnote)).accessibilityIdentifier("native.capture.tripPending")
            }
        }
    }

    struct NativeCaptureDock<Label: View>: View {
        let enabled: Bool
        let identifier: String
        let action: () -> Void
        @ViewBuilder let label: () -> Label

        var body: some View {
            Button(action: action) {
                label().frame(maxWidth: .infinity)
            }
            .lumenPrimaryAction()
            .controlSize(.large)
            .disabled(!enabled)
            .padding(.horizontal)
            .padding(.bottom, 8)
            .accessibilityIdentifier(identifier)
        }
    }

    struct NativeCaptureProgress: View {
        let session: NativeCaptureSession

        private var bundle: LocalizedStringResource.BundleDescription {
            .atURL(Bundle.veyrandiUI.bundleURL)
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

    struct NativeDocumentRunStatus: View {
        let label: LocalizedStringResource
        let sweeps: Bool
        let onCancel: (() -> Void)?
        @Environment(\.locale) private var locale

        var body: some View {
            var localized = label
            localized.locale = locale
            return OrbStatusLayout(accessibilitySize: false) {
                Text(localized).font(Font.allo(.body)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("orb.status")
                if let onCancel {
                    Button(action: onCancel) {
                        Text("Cancel", bundle: Bundle.veyrandiUI)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .accessibilityIdentifier("orb.cancel")
                }
            }
            .scanSweep(active: sweeps)
        }
    }
#endif
