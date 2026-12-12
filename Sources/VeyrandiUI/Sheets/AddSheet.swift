#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    struct AddSheet: View {
        enum InitialSource {
            case edit(LedgerEvent), draft(UUID), template(EntryTemplate), duplicate(LedgerEvent)
            case planPayment(NativePlanEntrySeed)
            case purchase(NativePurchaseEntrySeed)
            case account(ScopedReference<AccountUnit>, cover: Money?)
        }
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
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewContentSession) var overview
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativeCaptureServices) var captureServices
        @Environment(\.nativeAttachmentStore) var attachmentStore
        @State var entry: NativeEntrySession?
        @State var capture: NativeCaptureSession?
        @State var parkedCapture: NativeCaptureSession?
        @State var form = false
        @State private var askClose = false
        @State var returningToChooser = false
        @State var appliedOpeningDefault = false
        @State var contextLinkFailed = false
        @State var explained: NativeCaptureExplainedMethod?

        var body: some View {
            NavigationStack {
                if let entry {
                    chooser(entry)
                        .onChange(of: capture == nil) { _, closed in if closed { Task { await entry.loadDrafts() } } }
                        .navigationDestination(isPresented: $form) {
                            Group {
                                if entry.saved {
                                    saved(entry)
                                } else {
                                    NativeEntryForm(entry: entry) {
                                        Task { if await entry.discard() { close() } }
                                    }
                                }
                            }
                            .navigationBarBackButtonHidden()
                            .toolbarTitleDisplayMode(.inline)
                            .toolbar {
                                NativeEntryToolbar(entry: entry, close: close) { returning in
                                    returningToChooser = returning; askClose = true
                                }
                            }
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
                } else {
                    ProgressView()
                }
            }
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
            .onChange(of: shell.reviewDraftID) { Task { _ = await openReviewDraft() } }
            .task {
                if entry == nil { entry = NativeEntrySession(ledger: ledger, attachments: attachmentStore) }
                await entry?.loadDrafts()
                if await openReviewDraft() { return }
                if let initial, entry?.draft == nil {
                    await initial.begin(in: entry, today: today, locale: locale)
                    if entry?.draft != nil { openForm() }
                } else {
                    await applyOpeningDefault()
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

        private func manualMethods(_ entry: NativeEntrySession) -> some View {
            Section {
                Button {
                    startManual(entry)
                } label: {
                    Label {
                        Text.shell("Manual")
                    } icon: {
                        Image(systemName: "keyboard")
                    }
                }
                .accessibilityIdentifier("native.entry.manual")
                .disabled(entry.busy || entry.draftReadState != .ready)
                Button {
                    startManual(entry, mode: .amountFirst)
                } label: {
                    Label {
                        Text.shell("Amount first")
                    } icon: {
                        Image(systemName: "number")
                    }
                }
                .accessibilityIdentifier("native.entry.amountFirst")
                .disabled(entry.busy || entry.draftReadState != .ready)
            }
        }

        private func chooser(_ entry: NativeEntrySession) -> some View {
            LumenList {
                Section { Text(verbatim: shell.space.name) }
                draftFailure(entry)
                manualMethods(entry)
                parkedReview
                NativeAddImportSection()
                NativeEntryRetainedDrafts(entry: entry, hidden: hidden, limit: 3) { resumeDraft($0, in: entry) }
                if let date = today { NativeEntryRecentList(entry: entry, date: date, open: openForm) }
                captureMethods(entry)
                NativeAddTemplatesSection(entry: entry, today: today, locale: locale, open: openForm)
                NativePurchaseCheckEntry()
                defaultsRecovery(entry)
                if let book = ledger.book {
                    NavigationLink {
                        LumenForm { NativeEntrySettings(page: .account(book.spaceID)) }
                            .navigationTitle(Text.shell("Default account")).toolbarTitleDisplayMode(.inline)
                    } label: {
                        Text.shell("Default account")
                    }
                    .accessibilityIdentifier("native.entry.defaultAccount")
                }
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
    }

    extension AddSheet {
        fileprivate func resumeDraft(_ draft: NativeEntryDraft, in entry: NativeEntrySession) {
            Task {
                await entry.resume(draft); openForm()
            }
        }
    }
#endif
