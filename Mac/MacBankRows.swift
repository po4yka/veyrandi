import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBankRows: View {
    @Bindable var session: NativeBankImportSession
    let preview: NativeImportPreview

    var body: some View {
        VStack(alignment: .leading) {
            ViewThatFits {
                HStack { totals }
                VStack(alignment: .leading) { totals }
            }
            Table(preview.rows) {
                TableColumn("Status") { row in status(row) }.width(min: 115)
                TableColumn("Date") { row in
                    if let date = row.date { MacFinancialDateText(day: date) }
                }
                TableColumn("Account") { row in
                    if let account = row.account { Text(verbatim: name(account)) }
                }
                TableColumn("Amount") { row in
                    if let amount = row.amount {
                        HStack {
                            Image(systemName: row.isIncome ? "arrow.down.left" : "arrow.up.right")
                                .accessibilityLabel(row.isIncome ? LocalizedStringKey("Income") : "Expense")
                            LumenMoneyText(money: amount, size: .row)
                        }
                    }
                }.width(min: 110)
                TableColumn("Note") { row in Text(verbatim: row.note) }
            }
            if session.step == .review {
                List {
                    Section("Balance after import") {
                        ForEach(session.balanceLines) { line in MacBankBalance(line: line) }
                    }
                    if !preview.createdCategories.isEmpty {
                        Section("New categories") {
                            ForEach(preview.createdCategories) { item in Text(verbatim: item.name) }
                        }
                    }
                    if !preview.createdRepeats.isEmpty {
                        Section("Repeating payments") {
                            ForEach(preview.createdRepeats) { item in Text(verbatim: item.name) }
                        }
                    }
                }.frame(minHeight: 80, maxHeight: 200)
            }
        }.padding()
    }

    @ViewBuilder private var totals: some View {
        LabeledContent("Ready rows", value: preview.readyRows.count, format: .number)
        LabeledContent("Errors", value: preview.failedCount, format: .number)
        LabeledContent("Duplicates", value: preview.duplicateCount, format: .number)
        LabeledContent("Possible duplicates", value: preview.possibleDuplicateCount, format: .number)
    }

    @ViewBuilder private func status(_ row: NativeImportRow) -> some View {
        switch row.state {
        case .ready, .excluded:
            Toggle(
                "Include",
                isOn: Binding(
                    get: { !session.settings.excluded.contains(row.id) },
                    set: { session.settings.excluded[includes: row.id] = !$0 }))
        case .duplicate: Text("Duplicate row")
        case .possibleDuplicate:
            Button("Keep possible duplicate") { session.settings.keptDuplicates.insert(row.id) }
        case .skipped: Text("Skipped")
        case .failed(let issues):
            ForEach(issues, id: \.self) { issue in Text(label(issue)).help(Text(label(issue))) }
        }
    }

    private func label(_ issue: NativeImportIssue) -> LocalizedStringKey {
        switch issue {
        case .date: "Check date"
        case .amount: "Check amount"
        case .splitTotal: "The split amounts must add up to the transaction total."
        case .splitIncomplete: "Review all parts of this transaction before import."
        case .precision: "Check decimal places"
        case .currency: "Check currency"
        case .account: "Check account"
        case .category: "Check category"
        case .transfer: "Check transfer"
        case .opening: "Check opening date"
        }
    }

    private func name(_ account: NativeImportAccountRef) -> String {
        switch account {
        case .existing(let unit): session.units.first { $0.unit.id == unit.id }?.name ?? ""
        case .planned(let key): preview.accounts.first { $0.key == key }?.name ?? ""
        }
    }
}

struct MacBankBalance: View {
    let line: NativeImportBalanceLine

    var body: some View {
        HStack {
            Text(verbatim: line.name)
            Spacer()
            if let before = line.before {
                LumenMoneyText(money: before, size: .row)
                Image(systemName: "arrow.forward").accessibilityHidden(true)
            }
            LumenMoneyText(money: line.after, size: .row)
        }
    }
}
