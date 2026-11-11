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

    func body(content: Content) -> some View {
        content.task(id: Trigger(basis: ledger?.financialRead?.basis, active: phase == .active)) {
            guard enabled, phase == .active else { return }
            await open()
        }
    }

    private struct Trigger: Hashable {
        let basis: CalculationReadBasis?
        let active: Bool
    }

    private func open() async {
        guard let ledger, let book = ledger.book, let store = NativeMessageCaptureLocation.store else { return }
        let mine = store.pending().filter { $0.spaceID == nil || $0.spaceID == book.spaceID.rawValue }
        guard !mine.isEmpty else { return }
        let units = book.units.filter { $0.metadata.state.isActive }
        let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current)
        guard let today else { return }
        var last: UUID?
        var finished: [NativeMessageCaptureRequest] = []
        for request in mine {
            do {
                // A message without an amount has nothing to review, so it leaves the inbox.
                guard
                    let drafts = try? request.drafts(
                        in: book, unit: units.count == 1 ? units.first : nil, today: today, locale: locale)
                else {
                    finished.append(request)
                    continue
                }
                for draft in drafts {
                    try await ledger.draftStore.save(draft)
                    last = draft.id
                }
                finished.append(request)
            } catch {
                continue
            }
        }
        try? store.remove(finished)
        if let last { shell.openEntryReview(draftID: last) }
    }
}
