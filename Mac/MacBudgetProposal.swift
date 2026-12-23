import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetProposal: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    @Binding var input: NativeCashBudgetProposalInput
    let finish: () -> Void
    @State private var review: NativeCashBudgetProposalPrepared?
    @State private var failed = false

    var body: some View {
        let rows = NativeCashBudgetProposalPreparation.previewIfAvailable(input, read: read)
        Group {
            Text("Distribute available money").font(Font.allo(.body, weight: .medium))
            ForEach(input.lines) { line in
                Toggle(isOn: selection(line.id)) { Text(verbatim: line.source.plan.budget.definition.name) }
                LabeledContent("Requested") { LumenMoneyText(money: line.requested, size: .row) }
                if let row = rows?.first(where: { $0.id == line.id }) {
                    LabeledContent("Suggested") { LumenMoneyText(money: row.suggested, size: .row) }
                    if row.shortage.isPositive {
                        LabeledContent("Shortfall") { LumenMoneyText(money: row.shortage, size: .row) }
                    }
                }
            }
            Toggle("Allow setting aside part of the amount", isOn: $input.allowPartial)
        }.disabled(review != nil)
        if failed || rows == nil { Text("The book changed. Reopen the editor.") }
        if let review {
            MacPlanConfirmation(
                ledger: ledger, read: read, command: review.command, back: { self.review = nil }, finish: finish)
        } else {
            HStack {
                Button("Cancel", action: finish)
                Button("Review changes") { prepare() }
                    .disabled(!ledger.canSave || rows?.contains(where: { $0.suggested.isPositive }) != true)
            }
        }
    }

    private func selection(_ id: EntityID<Budget>) -> Binding<Bool> {
        Binding(
            get: { input.selected.contains(id) },
            set: { value in
                if value { input.selected.insert(id) } else { input.selected.remove(id) }
            })
    }

    private func prepare() {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else { failed = true; return }
        do {
            review = try NativeCashBudgetProposalPreparation.prepare(
                input, read: read, deviceID: session.deviceID, at: Date())
            failed = false
        } catch { failed = true }
    }
}
