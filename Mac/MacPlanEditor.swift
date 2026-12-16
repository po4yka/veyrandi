import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
final class MacPlanDraft {
    struct Key: Hashable {
        let kind: MacPlanKind
        let id: String?
    }

    let key: Key
    private(set) var read: FinancialEngineRead
    let original: MacPlanRow?
    private(set) var changed = false
    var plan = MacPlanForm.Fields() {
        didSet { if oldValue.loaded { changed = true } }
    }
    var budget = MacBudgetForm.Fields() {
        didSet { if oldValue.loaded { changed = true } }
    }
    var subscription: NativeSubscriptionFields? {
        didSet { if oldValue != nil { changed = true } }
    }

    func resumeCreation(in latest: FinancialEngineRead) {
        if original == nil, latest.basis.storeID == read.basis.storeID {
            read = latest
        }
    }

    init(key: Key, read: FinancialEngineRead, original: MacPlanRow?) {
        self.key = key
        self.read = read
        self.original = original
    }
}

struct MacPlanEditor: View {
    let ledger: MacLedger
    @Bindable var draft: MacPlanDraft
    let finish: (Bool) -> Void
    @State private var discarding = false

    var body: some View {
        Group {
            switch draft.key.kind {
            case .budget:
                MacBudgetForm(
                    ledger: ledger, read: draft.read, original: draft.original, finish: close, draft: draft)
            case .subscription:
                MacSubscriptionForm(
                    ledger: ledger, read: draft.read, original: draft.original, finish: close,
                    input: $draft.subscription)
            default:
                MacPlanForm(
                    ledger: ledger, read: draft.read, kind: draft.key.kind, original: draft.original, finish: close,
                    draft: draft)
            }
        }
        .confirmationDialog("Discard changes to this plan?", isPresented: $discarding) {
            Button("Discard", role: .destructive) { finish(false) }
            Button("Keep editing", role: .cancel) {}
        }
    }

    private func close(_ saved: Bool) {
        if saved || !draft.changed { finish(saved) } else { discarding = true }
    }
}
