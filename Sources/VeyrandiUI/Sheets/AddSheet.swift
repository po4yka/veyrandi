#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    /// Add owns its navigation and close policy so the shared sheet chrome cannot discard raw input.
    struct AddSheet: View {
        enum InitialSource { case edit(LedgerEvent), template(EntryTemplate), duplicate(LedgerEvent) }
        var initial: InitialSource?
        let close: () -> Void
        let configurePresentation: (NativeAddSheetOptions) -> Void

        init(
            initial: InitialSource? = nil, close: @escaping () -> Void,
            configurePresentation: @escaping (NativeAddSheetOptions) -> Void
        ) {
            self.initial = initial
            self.close = close
            self.configurePresentation = configurePresentation
        }
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewContentSession) private var overview
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCaptureServices) private var captureServices
        @Environment(\.nativeAttachmentStore) private var attachmentStore
        @State private var entry: NativeEntrySession?
        @State private var capture: NativeCaptureSession?
        /// A review that waits while one of its cards is open in the form.
        @State private var parkedCapture: NativeCaptureSession?
        @State private var form = false
        @State private var askClose = false
        @State private var returningToChooser = false
        @State private var appliedOpeningDefault = false
        @State private var contextLinkFailed = false

        var body: some View {
            NavigationStack {
                if let entry {
                    chooser(entry)
                        // A capture can leave a saved draft that waits for its trip link, so Drafts reloads.
                        .onChange(of: capture == nil) { _, closed in if closed { Task { await entry.loadDrafts() } } }
                        .navigationDestination(isPresented: $form) {
                            Group {
                                if entry.saved { saved(entry) } else { NativeEntryForm(entry: entry) }
                            }
                            .navigationBarBackButtonHidden()
                            .toolbarTitleDisplayMode(.inline)
                            .toolbar { entryToolbar(entry) }
                        }
                        .navigationDestination(
                            isPresented: .init(get: { capture != nil }, set: { if !$0 { capture = nil } })
                        ) {
                            if let capture, let date = today {
                                NativeCaptureFlow(
                                    session: capture, today: date,
                                    openForm: { openCaptured($0, entry: entry, adopted: $1) },
                                    back: { self.capture = nil }, close: close)
                            }
                        }
                } else {
                    ProgressView()
                }
            }
            .background(Color(uiColor: UIColor.systemGroupedBackground))
            .onChange(of: presentationOptions, initial: true) { _, options in
                configurePresentation(options)
            }
            .confirmationDialog(Text.shell("Keep this draft?"), isPresented: $askClose, titleVisibility: .visible) {
                Button {
                } label: {
                    Text.shell("Keep editing")
                }
                Button {
                    Task { if await entry?.pause() == true { await finishClose() } }
                } label: {
                    Text.shell("Save draft and close")
                }
                Button(role: .destructive) {
                    Task {
                        guard let entry, !entry.busy else { return }
                        if await entry.discard() { await finishClose() }
                    }
                } label: {
                    Text.shell("Discard draft")
                }
                .disabled(entry?.busy != false)
            }
            .onDisappear { overview?.clearPendingEntry() }
            .task {
                if entry == nil { entry = NativeEntrySession(ledger: ledger) }
                await entry?.loadDrafts()
                if let initial, entry?.draft == nil {
                    switch initial {
                    case .edit(let event): await entry?.beginEdit(event, locale: locale)
                    case .template(let template):
                        if let date = today { await entry?.startTemplate(template, date: date, locale: locale) }
                    case .duplicate(let event):
                        if let date = today, let book = ledger.book,
                            let operation = try? NativeEntryRecentOperation(event: event, book: book)
                        {
                            await entry?.repeatRecent(operation, date: date, locale: locale)
                        }
                    }
                    if entry?.draft != nil { openForm() }
                } else if !appliedOpeningDefault {
                    appliedOpeningDefault = true
                    let loaded = await entry?.loadDefaults() == true
                    if loaded, let mode = entry?.defaults?.mode, mode != .chooseMethod, let date = today {
                        await entry?.start(date: date, locale: locale, mode: mode)
                        if entry?.draft != nil, entry?.saved == false { openForm() }
                    }
                }
            }
        }

        private var presentationOptions: NativeAddSheetOptions {
            NativeAddSheetOptions(
                largeOnly: dynamicTypeSize.isAccessibilitySize || form || capture != nil
                    || (initial != nil && entry?.draft == nil),
                preventsDismiss: (form && entry?.saved != true) || (capture != nil && capture?.phase != .saved)
                    || parkedCapture != nil
            )
        }

        private func chooser(_ entry: NativeEntrySession) -> some View {
            List {
                Section { Text(verbatim: shell.space.name) }
                draftFailure(entry)
                Section {
                    Button {
                        Task {
                            guard let date = today else { return }
                            await entry.start(date: date, locale: locale)
                            if entry.draft != nil, !entry.saved { openForm() }
                        }
                    } label: {
                        Label {
                            Text.shell("Manual")
                        } icon: {
                            Image(systemName: "keyboard")
                        }
                    }
                    .accessibilityIdentifier("native.entry.manual")
                    .disabled(entry.busy || entry.draftReadState != .ready)
                }
                parkedReview
                captureMethods(entry)
                retainedDrafts(entry)
                if let date = today { NativeEntryRecentList(entry: entry, date: date, open: openForm) }
                defaultsRecovery(entry)
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, 0, for: .scrollContent)
            .navigationTitle(Text.shell("Add"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if !form {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { close() }.accessibilityIdentifier("shell.sheet.close")
                    }
                }
            }
            .accessibilityIdentifier("native.entry.chooser")
        }
        @ToolbarContentBuilder private func entryToolbar(_ entry: NativeEntrySession) -> some ToolbarContent {
            if entry.saved {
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
                    .accessibilityIdentifier("native.entry.done")
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        returningToChooser = false; askClose = true
                    } label: {
                        Label {
                            Text.shell("Cancel")
                        } icon: {
                            Image(systemName: "xmark")
                        }
                    }
                    .disabled(entry.busy).accessibilityIdentifier("native.entry.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        returningToChooser = true; askClose = true
                    } label: {
                        Label {
                            Text.shell("Choose method")
                        } icon: {
                            NativeToolbarInkSymbol.image(
                                systemName: "square.grid.2x2", palette: palette,
                                colorScheme: colorScheme, contrast: contrast, displayScale: displayScale)
                        }
                    }
                    .disabled(entry.busy)
                }
            }
        }

    }

    extension AddSheet {
        /// Text card, Voice, Receipt or photo, and File import. Each ends in the draft review; nothing saves before it.
        @ViewBuilder private func captureMethods(_ entry: NativeEntrySession) -> some View {
            if let captureServices {
                Section {
                    method(.text, "Text card", "text.bubble", entry: entry, services: captureServices)
                    method(.voice, "Voice", "mic", entry: entry, services: captureServices)
                    method(.receipt, "Receipt or photo", "doc.text.viewfinder", entry: entry, services: captureServices)
                    method(.document, "File import", "doc", entry: entry, services: captureServices)
                } header: {
                    Text.shell("With AI")
                }
            }
        }

        private func method(
            _ source: NativeCaptureSource, _ title: LocalizedStringKey, _ symbol: String, entry: NativeEntrySession,
            services: NativeCaptureServices
        ) -> some View {
            Button {
                let overview = overview
                capture = NativeCaptureSession(
                    source: source, ledger: ledger, services: services, attachments: attachmentStore,
                    tripID: overview?.pendingTripID,
                    linkTrip: { draft, read in await overview?.linkAcceptedEntry(draft, read: read) ?? false })
            } label: {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .disabled(entry.busy || entry.draftReadState != .ready)
            .accessibilityIdentifier("native.entry.capture.\(source.rawValue)")
        }

        /// A card that needs a decision continues in the ordinary form as an unsaved draft. The other cards wait in
        /// the parked review; the card leaves the review only after the form has its draft.
        private func openCaptured(
            _ draft: NativeEntryDraft, entry: NativeEntrySession, adopted: @escaping @MainActor () -> Void
        ) {
            Task {
                await entry.adopt(draft)
                guard entry.draft?.id == draft.id, !entry.saved else { return }
                adopted()
                if let session = capture, !session.cards.isEmpty || !session.notUnderstood.isEmpty {
                    parkedCapture = session
                }
                capture = nil
                openForm()
            }
        }

        @ViewBuilder private var parkedReview: some View {
            if let parkedCapture {
                Section { NativeCaptureParkedButton(session: parkedCapture, resume: resumeParkedReview) }
            }
        }

        private func resumeParkedReview() {
            form = false
            capture = parkedCapture
            parkedCapture = nil
        }

        @ViewBuilder private func retainedDrafts(_ entry: NativeEntrySession) -> some View {
            if !entry.retained.isEmpty {
                Section {
                    ForEach(entry.retained, id: \.id) { draft in
                        Button {
                            Task {
                                await entry.resume(draft); openForm()
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                if hidden {
                                    Text.shell("Record")
                                } else {
                                    Text.shell(LocalizedStringKey(draft.kind.rawValue.capitalized))
                                    Text(verbatim: draft.note).lineLimit(2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .accessibilityIdentifier("native.entry.draft.\(draft.id.uuidString)")
                    }
                } header: {
                    Text.shell("Drafts")
                }
            }
        }
        @ViewBuilder private func draftFailure(_ entry: NativeEntrySession) -> some View {
            if entry.draftReadState == .failed || entry.failure == .draftStorage {
                Section {
                    Text.shell("Your drafts could not be opened. Retry before starting another record.")
                    Button {
                        Task { await entry.loadDrafts() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }
        @ViewBuilder private func defaultsRecovery(_ entry: NativeEntrySession) -> some View {
            if entry.defaultsUnavailable {
                Section {
                    Text.shell("Entry defaults could not be opened. Manual entry remains available.")
                    Button {
                        Task {
                            if case .template(let template) = initial, let date = today {
                                await entry.startTemplate(template, date: date, locale: locale)
                                if entry.draft != nil { openForm() }
                            } else {
                                await entry.loadDefaults()
                            }
                        }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }
        private func finishClose() async {
            if returningToChooser { form = false; await entry?.loadDrafts() } else { close() }
        }
        /// The day of a new record: the day that a caller asked for, or today.
        private var today: FinancialDate? {
            if let requested = shell.addDate { return requested }
            let parts = Calendar(identifier: .gregorian).dateComponents(
                [.year, .month, .day], from: referenceDate ?? Date())
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return try? FinancialDate(year: year, month: month, day: day)
        }
        private func openForm() {
            let draft = entry?.draft
            if let tripID = overview?.pendingTripID, draft?.original == nil, draft?.overviewTripID == nil {
                let travel = NativeTripTravel.unit(tripID, trips: overview?.value?.trips, book: ledger.book)
                entry?.updateInput { input in
                    input.overviewTripID = tripID
                    if let travel, input.kind != .income { input.source = travel }
                }
            }
            form = true
        }
        private func saved(_ entry: NativeEntrySession) -> some View {
            ContentUnavailableView {
                Label {
                    Text.shell("Saved")
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
                .accessibilityIdentifier("native.entry.saved")
            } description: {
                Text.shell("Your record is stored in this space.")
            } actions: {
                if contextLinkFailed {
                    Text.shell("Your record is saved, but its trip link is not saved yet. Retry the link.")
                        .accessibilityIdentifier("native.entry.context.failure")
                    Button {
                        Task { await finishContextLink(entry) }
                    } label: {
                        Text.shell("Retry trip link")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.context.retry")
                    Button {
                        Task {
                            if await entry.abandonOverviewLink() {
                                contextLinkFailed = false; overview?.clearPendingEntry()
                            }
                        }
                    } label: {
                        Text.shell("Keep record without trip")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.context.skip")
                }
                Button {
                    Task {
                        if let date = today { await entry.start(date: date, locale: locale, mode: entry.inputMode) }
                        if let tripID = overview?.pendingTripID { entry.updateInput { $0.overviewTripID = tripID } }
                    }
                } label: {
                    Text.shell("Add another")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.entry.another")
                .disabled(contextLinkFailed || entry.busy || entry.draft?.overviewTripID != nil)
                if let parkedCapture {
                    NativeCaptureParkedButton(session: parkedCapture, resume: resumeParkedReview)
                        .buttonStyle(.actionCapsule)
                }
            }
            .navigationTitle(Text.shell("Saved"))
            .task(id: entry.draft?.eventID) { await finishContextLink(entry) }
        }

        private func finishContextLink(_ entry: NativeEntrySession) async {
            guard let draft = entry.draft, draft.overviewTripID != nil else { return }
            guard let overview, let read = ledger.financialRead,
                await overview.linkAcceptedEntry(draft, read: read)
            else { contextLinkFailed = true; return }
            guard let accepted = overview.value else { contextLinkFailed = true; return }
            contextLinkFailed = !(await entry.finishOverviewLink(accepted: accepted))
        }
    }
#endif
