#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    extension AddSheet {
        @ViewBuilder func captureFlow(_ entry: NativeEntrySession) -> some View {
            if let capture, let date = today {
                NativeCaptureFlow(
                    session: capture, today: date,
                    openForm: { openCaptured($0, entry: entry, adopted: $1) },
                    back: { self.capture = nil }, close: close)
            }
        }

        func applyOpeningDefault() async {
            guard !appliedOpeningDefault else { return }
            appliedOpeningDefault = true
            defer { opening = false }
            let loaded = await entry?.loadDefaults() == true
            if loaded, let date = today {
                await entry?.start(
                    date: date, locale: locale, mode: .amountFirst, followsDateMode: shell.addDate == nil)
                if entry?.draft != nil, entry?.saved == false {
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { openForm() }
                }
            }
        }

        func openReviewDraft() async -> Bool {
            guard initial == nil, capture == nil, let id = shell.reviewDraftID, let entry, !entry.busy,
                entry.draft == nil || entry.saved
            else { return false }
            shell.clearEntryReview()
            form = await entry.resumeSavedDraft(id: id) || form
            return form
        }

        @ViewBuilder func captureMethods(_ entry: NativeEntrySession) -> some View {
            if let captureServices {
                NativeCaptureMethodList(
                    services: captureServices,
                    disabled: entry.busy || entry.draftReadState != .ready || parkedCapture != nil,
                    start: startCapture, explain: { explained = $0 })
            }
        }

        func startManual(_ entry: NativeEntrySession, mode: NativeEntryMode = .fullForm) {
            Task {
                guard let date = today else { return }
                await entry.start(date: date, locale: locale, mode: mode, followsDateMode: shell.addDate == nil)
                if entry.draft != nil, !entry.saved {
                    openForm()
                }
            }
        }

        func startCapture(_ source: NativeCaptureSource) {
            guard let captureServices, parkedCapture == nil else { return }
            let overview = overview
            capture = NativeCaptureSession(
                source: source, ledger: ledger, services: captureServices, attachments: attachmentStore,
                tripID: overview?.pendingTripID,
                linkTrip: { draft, read in await overview?.linkAcceptedEntry(draft, read: read) ?? false })
        }

        func openCaptured(
            _ draft: NativeEntryDraft, entry: NativeEntrySession, adopted: @escaping @MainActor () -> Void
        ) {
            Task {
                var draft = draft
                draft.captureSource = capture?.source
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

        @ViewBuilder var parkedReview: some View {
            if let parkedCapture {
                Section { NativeCaptureParkedButton(session: parkedCapture, resume: resumeParkedReview) }
            }
        }

        func resumeParkedReview() {
            form = false
            capture = parkedCapture
            parkedCapture = nil
        }

        @ViewBuilder func draftFailure(_ entry: NativeEntrySession) -> some View {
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
        @ViewBuilder func defaultsRecovery(_ entry: NativeEntrySession) -> some View {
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
        func finishClose() async {
            if returnsToChooser {
                form = false; returningToChooser = false; await entry?.loadDrafts()
            } else {
                close()
            }
        }
        func leave() {
            if parkedCapture == nil { close() } else { askDiscardCapture = true }
        }
        var today: FinancialDate? {
            shell.addDate ?? ledger.financialDay(referenceDate)
        }
        func openForm() {
            let draft = entry?.draft
            if let tripID = overview?.pendingTripID, draft?.original == nil, draft?.overviewTripID == nil,
                draft?.planPayment == nil
            {
                let travel = NativeTripTravel.unit(tripID, trips: overview?.value?.trips, book: ledger.book)
                entry?.updateInput { input in
                    input.overviewTripID = tripID
                    if let travel, input.kind != .income { input.source = travel }
                }
            }
            form = true
        }
        func saved(_ entry: NativeEntrySession) -> some View {
            ContentUnavailableView {
                Label {
                    Text.shell(entry.draft?.original == nil ? "Saved" : "Changes saved")
                } icon: {
                    NativeSavedMark()
                }
                .accessibilityIdentifier("native.entry.saved")
            } description: {
                NativeEntrySavedSummary(entry: entry)
            } actions: {
                if contextLinkFailed {
                    NativeEntryContextLinkFailure(
                        plan: entry.draft?.planPayment != nil,
                        retry: { await finishContextLink(entry) },
                        keep: {
                            if await entry.keepRecordWithoutPlan(life: life) {
                                contextLinkFailed = false; overview?.clearPendingEntry()
                            }
                        })
                }
                if entry.draft?.original == nil {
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
                    .disabled(
                        contextLinkFailed || entry.busy || entry.draft?.overviewTripID != nil
                            || entry.draft?.planPayment != nil)
                }
                if let parkedCapture {
                    NativeCaptureParkedButton(session: parkedCapture, resume: resumeParkedReview)
                        .buttonStyle(.actionCapsule)
                }
            }
            .navigationTitle(
                Text.shell(hidden ? "Saved" : LocalizedStringKey(entry.draft?.kind.rawValue.capitalized ?? "Saved"))
            )
            .task(id: entry.draft?.eventID) { await finishContextLink(entry) }
        }

        func finishContextLink(_ entry: NativeEntrySession) async {
            if entry.draft?.planPayment != nil {
                contextLinkFailed = !(await entry.finishPlanLink(life: life, referenceDate: referenceDate))
                return
            }
            guard let draft = entry.draft, draft.overviewTripID != nil else { return }
            guard let overview, let read = ledger.financialRead,
                await overview.linkAcceptedEntry(draft, read: read)
            else { contextLinkFailed = true; return }
            guard let accepted = overview.value else { contextLinkFailed = true; return }
            contextLinkFailed = !(await entry.finishOverviewLink(accepted: accepted))
        }
    }
#endif
