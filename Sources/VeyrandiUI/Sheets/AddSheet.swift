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
                                    requestClose(entry, returning: returning)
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
                    NativeManualMethod(
                        title: dynamicTypeSize.isAccessibilitySize ? nil : "Quick entry", detail: "Amount first"
                    ) {
                        startManual(entry, mode: .amountFirst)
                    }
                    .accessibilityIdentifier("native.entry.amountFirst")
                    NativeManualMethod(title: "Full form", detail: "Type and account") {
                        startManual(entry)
                    }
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

    struct NativeEntryMethodPair<Content: View>: View {
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height
        var joined = false
        @ViewBuilder var content: Content

        var body: some View {
            let layout =
                textSize >= .xxLarge && (height != .compact || joined)
                ? AnyLayout(VStackLayout(spacing: joined ? 0 : 8))
                : AnyLayout(HStackLayout(spacing: joined ? 0 : 12))
            layout { content }.fixedSize(horizontal: false, vertical: true)
        }
    }

    private struct NativeManualMethod: View {
        let title: LocalizedStringKey?
        let detail: LocalizedStringKey
        let action: () -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.isEnabled) private var enabled
        @Environment(\.colorScheme) private var scheme

        private var titleInk: Color {
            guard enabled else { return .secondary }
            return scheme == .dark ? .primary : Lumen.tint(palette)
        }

        var body: some View {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(title ?? detail).font(.body.weight(.medium))
                        .foregroundStyle(titleInk)
                    if !textSize.isAccessibilitySize {
                        Text.shell(detail).font(.footnote)
                            .foregroundStyle(scheme == .dark ? Color.primary : Lumen.secondaryInk)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .lumenCard(padding: 16, hue: Lumen.tint(palette))
            }
            .buttonStyle(.lumenPress)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text.shell(title ?? detail))
            .accessibilityHint(Text.shell(detail), isEnabled: title != nil)
        }
    }

    extension AddSheet {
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
