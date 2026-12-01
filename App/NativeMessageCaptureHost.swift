import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeMessageCaptureHost: ViewModifier {
    let ledger: NativeLedgerSession?
    let shell: ShellState
    let enabled: Bool
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @State private var work: Task<Void, Never>?

    func body(content: Content) -> some View {
        content.task(id: Trigger(basis: ledger?.financialRead?.basis, active: phase == .active)) {
            guard enabled, phase == .active else { return }
            let earlier = work
            let run = Task {
                await earlier?.value
                await open()
            }
            work = run
            await run.value
        }
    }

    private struct Trigger: Hashable {
        let basis: CalculationReadBasis?
        let active: Bool
    }

    private func open() async {
        guard let ledger, let book = ledger.book, let store = NativeMessageCaptureLocation.store,
            let drafts = ledger.draftStore as? any NativeEntryDraftImporting
        else { return }
        let mine = store.pending().filter { $0.spaceID == nil || $0.spaceID == book.spaceID.rawValue }
        guard !mine.isEmpty else { return }
        let units = book.units.filter { $0.metadata.state.isActive }
        let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current)
        guard let today else { return }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var last: UUID?
        var finished: [NativeMessageCaptureRequest] = []
        for pending in mine {
            do {
                guard let request = try store.claim(pending.id, for: book.spaceID.rawValue) else { continue }
                let accepted: [NativeEntryDraft]
                do {
                    accepted = try request.drafts(
                        in: book, unit: units.count == 1 ? units.first : nil, today: today, locale: locale,
                        calendar: calendar)
                } catch {
                    NativeFailureLog.record("message capture drafts", error)
                    finished.append(request)
                    continue
                }
                last = try await drafts.importDrafts(accepted, requestID: request.id) ?? last
                finished.append(request)
            } catch {
                NativeFailureLog.record("message capture import", error)
                continue
            }
        }
        do {
            try store.remove(finished)
        } catch {
            NativeFailureLog.record("message capture remove", error)
        }
        if let last { shell.openEntryReview(draftID: last) }
    }
}
