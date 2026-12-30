#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCaptureFlow: View {
        let session: NativeCaptureSession
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        let back: () -> Void
        let close: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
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
                            .keyboardShortcut(.cancelAction)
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
                            .keyboardShortcut(.cancelAction)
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
                case .receipt: NativeCaptureImageInput(session: session, today: today, openForm: openForm)
                case .document: NativeCaptureFileInput(session: session, today: today, openForm: openForm)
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

        private func line(_ record: NativeCaptureSavedRecord) -> String {
            let name = hidden ? NativeRecordLine.masked(record.name) : record.name
            let amount = hidden ? "" : Localizer(locale: locale).money(record.amount)
            return [name, amount].filter { !$0.isEmpty }.joined(separator: " · ")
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
                        ForEach(session.firstSavedRecords(5)) { record in
                            Text(verbatim: line(record))
                        }
                        if session.savedRecordCount > 5 {
                            Text.shell("And \(session.savedRecordCount - 5) more")
                        }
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

    struct NativeCapturePathCaption: View {
        let session: NativeCaptureSession

        var body: some View {
            if session.route == .cloud, let cloud = session.cloud {
                Label {
                    Text.shell("Your text goes to \(cloud.recipient.name) for analysis.")
                } icon: {
                    Image(systemName: NativeDataPath.cloud.symbol)
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.capture.path.cloud")
            } else {
                Label {
                    Text.shell("Analyzed on this device. Nothing is sent.")
                } icon: {
                    Image(systemName: NativeDataPath.device.symbol)
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.capture.path.device")
            }
        }
    }

    struct NativeCaptureRoutePicker: View {
        @Bindable var session: NativeCaptureSession

        var body: some View {
            if let cloud = session.cloud {
                LumenPicker(selection: $session.route) {
                    Text.shell("On this device").tag(NativeCaptureRouteKind.onDevice)
                    Text(verbatim: cloud.recipient.name).tag(NativeCaptureRouteKind.cloud)
                } label: {
                    Text.shell("Analysis")
                }
                .accessibilityIdentifier("native.capture.route")
            }
        }
    }
#endif
