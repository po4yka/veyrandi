import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// Turns waiting bank messages and shared text of the open book into unsaved drafts and opens the last one for
/// review. A message whose drafts cannot be saved waits for the next launch. Isolated test stores read no message.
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
            // One run at a time, and each run ends: a restarted task must not read a message that the earlier run
            // has saved as drafts and not yet removed from the inbox.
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
            let drafts = ledger.draftStore as? any NativeMessageDraftStore
        else { return }
        let mine = store.pending().filter { $0.spaceID == nil || $0.spaceID == book.spaceID.rawValue }
        guard !mine.isEmpty else { return }
        let units = book.units.filter { $0.metadata.state.isActive }
        let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current)
        guard let today else { return }
        // The day a message came is a Gregorian day, also when the device shows another calendar.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var last: UUID?
        var finished: [NativeMessageCaptureRequest] = []
        for pending in mine {
            do {
                guard let request = try store.claim(pending.id, for: book.spaceID.rawValue) else { continue }
                // A message without an amount has nothing to review, so it leaves the inbox.
                guard
                    let accepted = try? request.drafts(
                        in: book, unit: units.count == 1 ? units.first : nil, today: today, locale: locale,
                        calendar: calendar)
                else {
                    finished.append(request)
                    continue
                }
                last = try await drafts.importMessage(request.id, drafts: accepted) ?? last
                finished.append(request)
            } catch {
                continue
            }
        }
        try? store.remove(finished)
        if let last { shell.openEntryReview(draftID: last) }
    }
}
