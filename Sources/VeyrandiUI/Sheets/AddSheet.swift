#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct AddSheet: View {
        var initial: EntrySource?
        let close: () -> Void
        let configurePresentation: (NativeAddSheetOptions) -> Void

        init(
            initial: EntrySource? = nil, close: @escaping () -> Void,
            configurePresentation: @escaping (NativeAddSheetOptions) -> Void
        ) {
            self.initial = initial
            self.close = close
            self.configurePresentation = configurePresentation
        }
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.colorScheme) private var scheme
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativeOverviewContentSession) var overview
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativeCaptureServices) var captureServices
        @Environment(\.nativeAttachmentStore) var attachmentStore
        @Environment(NativeRecordUndoNotice.self) private var recordNotice: NativeRecordUndoNotice?
        @State var entry: NativeEntrySession?
        @State var capture: NativeCaptureSession?
        @State var parkedCapture: NativeCaptureSession?
        @State var form = false
        @State private var askClose = false
        @State private var closesOnSave = false
        @State var askDiscardCapture = false
        @State var returningToChooser = false
        @State var appliedOpeningDefault = false
        @State var opening = true
        @State var formIsRoot = true
        @State var contextLinkFailed = false
        @State var explained: NativeCaptureExplainedMethod?
        @State var droppedFile: URL?

        var body: some View {
            NavigationStack {
                if formIsRoot, form, let entry {
                    entryPage(entry)
                } else if formIsRoot, opening {
                    openingPage
                } else if let entry {
                    chooser(entry)
                        .onChange(of: capture == nil) { _, closed in if closed { Task { await entry.loadDrafts() } } }
                        .navigationDestination(isPresented: formPresentation(entry)) {
                            entryPage(entry)
                        }
                        .navigationDestination(item: $explained) { method in
                            NativeCaptureMethodExplanation(
                                method: method,
                                openForm: {
                                    explained = nil; startManual(entry)
                                },
                                openText: method.source == .voice
                                    ? {
                                        explained = nil; startCapture(.text)
                                    } : nil)
                        }
                        .navigationDestination(
                            isPresented: .init(get: { capture != nil }, set: { if !$0 { capture = nil } })
                        ) {
                            captureFlow(entry)
                        }
                }
            }
            .onChange(of: presentationOptions, initial: true) { _, options in
                configurePresentation(options)
            }
            .confirmationDialog(
                Text.shell(entry?.draft?.original == nil ? "Keep this draft?" : "Discard these changes?"),
                isPresented: $askClose, titleVisibility: .visible
            ) {
                Button {
                } label: {
                    Text.shell("Keep editing")
                }
                Button {
                    Task { if await entry?.pause() == true { await finishClose() } }
                } label: {
                    Text.shell(returnsToChooser ? "Save draft and choose method" : "Save draft and close")
                }
                Button(role: .destructive) {
                    Task {
                        guard let entry, !entry.busy else { return }
                        if await entry.discard() { await finishClose() }
                    }
                } label: {
                    Text.shell(entry?.draft?.original == nil ? "Discard draft" : "Discard changes")
                }
                .disabled(entry?.busy != false)
            }
            .modifier(
                NativeParkedCaptureDiscard(
                    isPresented: $askDiscardCapture, review: resumeParkedReview,
                    discard: {
                        parkedCapture = nil; close()
                    })
            )
            .onAppear(perform: openAtOnce)
            .onDisappear {
                overview?.clearPendingEntry(); removeDroppedFile()
            }
            .onChange(of: shell.reviewDraftID) { Task { _ = await openReviewDraft() } }
            .task {
                if entry == nil { entry = NativeEntrySession(ledger: ledger, attachments: attachmentStore) }
                if await openDroppedReceipt() { return }
                if form { await finishOpeningAtOnce(); return }
                await entry?.loadDrafts()
                if await openReviewDraft() { finishOpening(); return }
                if let initial, entry?.draft == nil {
                    await initial.begin(in: entry, today: today, locale: locale)
                    if entry?.draft != nil { openForm() }
                    finishOpening()
                } else {
                    await applyOpeningDefault()
                }
            }
        }

        var returnsToChooser: Bool { returningToChooser || parkedCapture != nil }

        private var presentationOptions: NativeAddSheetOptions {
            NativeAddSheetOptions(
                largeOnly: dynamicTypeSize.isAccessibilitySize || form || opening || capture != nil
                    || (initial != nil && entry?.draft == nil),
                preventsDismiss: (form && entry?.saved != true) || (capture != nil && capture?.phase != .saved)
                    || parkedCapture != nil
            )
        }

        private func manualMethods(_ entry: NativeEntrySession) -> some View {
            Section {
                NativeManualMethod {
                    startManual(entry)
                }
                .accessibilityIdentifier("native.entry.manual")
                .disabled(entry.busy || entry.draftReadState != .ready)
                .listRowInsets(EdgeInsets())
                .lumenOpenRows()
            } header: {
                NativeBookDestination(spaceID: ledger.spaceID, context: .entry).textCase(nil)
                    .foregroundStyle(scheme == .dark ? Color.primary : Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        private func chooser(_ entry: NativeEntrySession) -> some View {
            LumenList {
                draftFailure(entry)
                manualMethods(entry)
                parkedReview
                captureMethods(entry)
                NativeEntryRetainedDrafts(entry: entry, hidden: hidden, limit: 3) { resumeDraft($0, in: entry) }
                if !hidden, let date = today { NativeEntryRecentList(entry: entry, date: date, open: openForm) }
                if hidden, ledger.book?.events.isEmpty == false {
                    Button {
                        shell.setAmountsHidden(false)
                    } label: {
                        Text.shell("Show amounts")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.showAmounts")
                }
                NativeAddTemplatesSection(entry: entry, today: today, locale: locale, open: openForm)
                NativeAddImportSection()
                NativePurchaseCheckEntry()
                defaultsRecovery(entry)
                if let book = ledger.book {
                    NavigationLink {
                        LumenForm { NativeEntrySettings(page: .account(book.spaceID)) }
                            .lumenSheetTitle("Default account")
                    } label: {
                        Text.shell("Default account")
                    }
                    .accessibilityIdentifier("native.entry.defaultAccount")
                }
            }
            .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
            .listSectionSpacing(.compact)
            .contentMargins(.top, 0, for: .scrollContent)
            .lumenSheetGround()
            .accessibilityIdentifier("native.entry.chooser")
            .lumenSheetTitle("Add")
            .toolbar {
                if !form {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { leave() }.keyboardShortcut(.cancelAction)
                            .accessibilityIdentifier("shell.sheet.close")
                    }
                }
            }
        }
    }

    extension AddSheet {
        private func formPresentation(_ entry: NativeEntrySession) -> Binding<Bool> {
            Binding(
                get: { form && !formIsRoot },
                set: { presented in
                    guard !presented, form, !entry.busy else { return }
                    if entry.saved {
                        leave()
                    } else {
                        requestClose(entry, returning: entry.draft?.original == nil)
                    }
                })
        }

        private func entryPage(_ entry: NativeEntrySession) -> some View {
            Group {
                if entry.saved && !closesOnSave {
                    saved(entry)
                } else {
                    NativeEntryForm(entry: entry) {
                        Task { if await entry.discard() { await finishClose() } }
                    }
                    .disabled(entry.saved)
                }
            }
            .nativeResultHaptic(.success, when: entry.saved)
            .onChange(of: entry.saved) { _, saved in if saved { finishSaved(entry) } }
            .onChange(of: entry.busy) { _, busy in
                if busy && !entry.saved { closesOnSave = closesAfterSave(entry) }
            }
            .navigationBarBackButtonHidden()
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                NativeEntryToolbar(entry: entry, close: leave) { returning in
                    requestClose(entry, returning: returning)
                }
            }
        }

        private func closesAfterSave(_ entry: NativeEntrySession) -> Bool {
            guard let draft = entry.draft else { return false }
            return draft.overviewTripID == nil && draft.planPayment == nil && parkedCapture == nil
                && recordNotice != nil
        }

        private func finishSaved(_ entry: NativeEntrySession) {
            guard closesOnSave, let draft = entry.draft, let recordNotice else { return }
            if let prior = draft.original {
                recordNotice.postEdit(prior: prior, ledger: ledger)
            } else {
                recordNotice.postSave(draft.eventID, ledger: ledger)
            }
            close()
        }

        private func requestClose(_ entry: NativeEntrySession, returning: Bool) {
            returningToChooser = returning
            Task {
                if await entry.canCloseWithoutConfirmation() {
                    if await entry.discard() { await finishClose() }
                } else {
                    askClose = true
                }
            }
        }

        fileprivate func resumeDraft(_ draft: NativeEntryDraft, in entry: NativeEntrySession) {
            Task {
                await entry.resume(draft); openForm()
            }
        }
    }
#endif
