import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeMessageCaptureHost: ViewModifier {
    let ledger: NativeLedgerSession?
    let shell: ShellState
    let lock: AppLockSession
    let enabled: Bool
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @State private var work: Task<Void, Never>?
    @State private var review: Review?

    private var canReview: Bool {
        enabled && phase == .active && !lock.shouldCover && shell.sheet == nil
    }

    func body(content: Content) -> some View {
        content.task(id: Trigger(basis: ledger?.financialRead?.basis, ready: canReview)) {
            guard canReview else { return }
            let earlier = work
            let run = Task {
                await earlier?.value
                await open()
            }
            work = run
            await withTaskCancellationHandler {
                await run.value
            } onCancel: {
                run.cancel()
            }
        }
    }

    private struct Trigger: Hashable {
        let basis: CalculationReadBasis?
        let ready: Bool
    }

    private struct Review {
        let spaceID: SpaceID
        let draftID: UUID
    }

    private func open() async {
        guard !Task.isCancelled, canReview, let ledger, let book = ledger.book,
            let store = NativeMessageCaptureLocation.store,
            let drafts = ledger.draftStore as? any NativeEntryDraftImporting
        else { return }
        let mine = await Self.pending(in: store, for: book.spaceID)
        guard !Task.isCancelled, canReview else { return }
        let units = book.units.filter { $0.metadata.state.isActive }
        let unit = units.count == 1 ? units.first : nil
        let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current)
        guard let today else { return }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var last: UUID?
        var finished: [NativeMessageCaptureRequest] = []
        for pending in mine {
            guard !Task.isCancelled, canReview else { break }
            do {
                guard let request = try store.claim(pending.id, for: book.spaceID.rawValue) else { continue }
                if let accepted = parsed(request, book: book, unit: unit, today: today, calendar: calendar) {
                    last = try await drafts.importDrafts(accepted, requestID: request.id) ?? last
                }
                finished.append(request)
            } catch {
                NativeFailureLog.record("message capture import", error)
                continue
            }
        }
        finish(finished, last: last, spaceID: book.spaceID, store: store)
    }

    private func finish(
        _ finished: [NativeMessageCaptureRequest], last: UUID?, spaceID: SpaceID, store: NativeMessageCaptureStore
    ) {
        do {
            try store.remove(finished)
        } catch {
            NativeFailureLog.record("message capture remove", error)
        }
        if let last { review = Review(spaceID: spaceID, draftID: last) }
        if !Task.isCancelled, canReview, let review, review.spaceID == spaceID {
            self.review = nil
            shell.openEntryReview(draftID: review.draftID)
        }
    }

    private func parsed(
        _ request: NativeMessageCaptureRequest, book: LedgerBook, unit: AccountUnit?, today: FinancialDate,
        calendar: Calendar
    ) -> [NativeEntryDraft]? {
        do {
            return try request.drafts(in: book, unit: unit, today: today, locale: locale, calendar: calendar)
        } catch {
            NativeFailureLog.record("message capture drafts", error)
            return nil
        }
    }

    @concurrent
    private static func pending(in store: NativeMessageCaptureStore, for spaceID: SpaceID) async
        -> [NativeMessageCaptureRequest]
    {
        store.pending().filter { $0.spaceID == nil || $0.spaceID == spaceID.rawValue }
    }
}
