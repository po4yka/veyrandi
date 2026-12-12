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
        @Environment(\.colorScheme) private var scheme
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativeOverviewContentSession) var overview
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativeCaptureServices) var captureServices
        @Environment(\.nativeAttachmentStore) var attachmentStore
        @State var entry: NativeEntrySession?
        @State var capture: NativeCaptureSession?
        @State var parkedCapture: NativeCaptureSession?
        @State var form = false
        @Namespace private var methods
        @State var selectedMethod: NativeEntryMode?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
                } else {
                    ProgressView()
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
                    Text.shell(returningToChooser ? "Save draft and choose method" : "Save draft and close")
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
            .onChange(of: form) { if !form { selectedMethod = nil } }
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
                NativeEntryMethodPair {
                    NativeManualMethod(mode: .amountFirst) {
                        startManual(entry, mode: .amountFirst, fromCard: true)
                    }
                    .matchedTransitionSource(id: NativeEntryMode.amountFirst, in: methods)
                    .accessibilityIdentifier("native.entry.amountFirst")
                    NativeManualMethod(mode: .fullForm) {
                        startManual(entry, fromCard: true)
                    }
                    .matchedTransitionSource(id: NativeEntryMode.fullForm, in: methods)
                    .accessibilityIdentifier("native.entry.manual")
                }
                .id(dynamicTypeSize.isAccessibilitySize)
                .disabled(entry.busy || entry.draftReadState != .ready)
                .listRowInsets(EdgeInsets())
                .lumenOpenRows()
            } header: {
                Text.shell("Saves to \(shell.space.name)").textCase(nil)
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
                    .accessibilityIdentifier("native.entry.showAmounts")
                }
                NativeAddTemplatesSection(entry: entry, today: today, locale: locale, open: openForm)
                NativeAddImportSection()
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
            .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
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

    private struct ManualTransition: ViewModifier {
        let mode: NativeEntryMode?
        let namespace: Namespace.ID
        let reduced: Bool

        func body(content: Content) -> some View {
            if let mode, !reduced {
                content.navigationTransition(.zoom(sourceID: mode, in: namespace))
            } else {
                content
            }
        }
    }

    extension AddSheet {
        private func formPresentation(_ entry: NativeEntrySession) -> Binding<Bool> {
            Binding(
                get: { form },
                set: { presented in
                    guard !presented, form, !entry.busy else { return }
                    if entry.saved {
                        close()
                    } else {
                        requestClose(entry, returning: entry.draft?.original == nil)
                    }
                })
        }

        private func entryPage(_ entry: NativeEntrySession) -> some View {
            Group {
                if entry.saved {
                    saved(entry)
                } else {
                    NativeEntryForm(entry: entry) {
                        Task { if await entry.discard() { close() } }
                    }
                }
            }
            .nativeResultHaptic(.success, when: entry.saved)
            .modifier(ManualTransition(mode: selectedMethod, namespace: methods, reduced: reduceMotion))
            .navigationBarBackButtonHidden()
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                NativeEntryToolbar(entry: entry, close: close) { returning in
                    requestClose(entry, returning: returning)
                }
            }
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
