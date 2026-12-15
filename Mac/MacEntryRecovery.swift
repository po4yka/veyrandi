import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacEntryRecovery: View {
    let ledger: MacLedger
    let entry: NativeReviewedLedgerCommand

    var body: some View {
        VStack(spacing: 12) {
            Text("Check the previous save").font(.body.weight(.medium))
            Text(entry.preparedAt, format: .dateTime.day().month().year().hour().minute())
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(entry.command.operations.indices, id: \.self) { index in
                        switch entry.command.operations[index] {
                        case .account(let account): Text(verbatim: account.name)
                        case .opening(let opening): MacMoneyText(money: opening.amount)
                        case .event(let event):
                            if let note = event.content.annotations.note { Text(verbatim: note).lineLimit(3) }
                            ForEach(event.components, id: \.id) { component in
                                MacMoneyText(money: component.amount)
                            }
                        case .trashEvents(let records):
                            LabeledContent("Move to Trash", value: records.count.formatted())
                        case .restore: Text("Restore")
                        default: EmptyView()
                        }
                    }
                }
            }
            if ledger.retentionUnknown || ledger.recoveryFailed {
                Text("Could not confirm the save. Check the book and try again.")
            }
            HStack {
                Button("Discard if unsaved") { resolve(discard: true) }
                Button("Retry original save") { resolve(discard: false) }
                    .buttonStyle(.borderedProminent)
                    .disabled(entry.basis.accessRevision != ledger.read?.basis.accessRevision)
            }
            .disabled(ledger.changingBook)
        }
        .padding()
    }

    private func resolve(discard: Bool) {
        Task {
            _ = await ledger.resolveEntry(entry, discard: discard)
        }
    }
}
