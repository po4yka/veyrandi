import Foundation
import VeyrandiCore

struct NativeImportLineMatches {
    struct Key: Hashable {
        let account: String
        let date: FinancialDate
        let amount: Money
        let purpose: ComponentPurpose

        init(account: NativeImportAccountRef, date: FinancialDate, amount: Money, purpose: ComponentPurpose) {
            switch account {
            case .existing(let unit): self.account = unit.id.rawValue.uuidString
            case .planned(let key): self.account = "planned \(key)"
            }
            self.date = date
            self.amount = amount
            self.purpose = purpose
        }
    }

    private var records: [Key: NativeRecordMatch] = [:]
    private var staged: [Key: [(source: String, row: String)]] = [:]

    init(book: LedgerBook) {
        let units = Dictionary(book.units.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let payees = Dictionary(
            book.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for event in book.events where event.metadata.state.hasFinancialEffect {
            for movement in event.content.movements {
                guard let unit = units[movement.accountUnit.id],
                    let component = event.components.first(where: { $0.id == movement.component.id }),
                    [.expense, .income, .refund, .transferPrincipal].contains(component.purpose)
                else { continue }
                let key = Key(
                    account: .existing(unit), date: event.dates.financialDate, amount: component.amount,
                    purpose: component.purpose)
                guard records[key] == nil else { continue }
                let name = component.counterparty.flatMap { payees[$0.id] } ?? event.content.note ?? ""
                records[key] = .init(name: name, date: key.date, amount: key.amount)
            }
        }
    }

    func match(_ key: Key, source: String) -> NativeRecordMatch? {
        if let record = records[key] { return record }
        guard let row = staged[key]?.first(where: { $0.source != source }) else { return nil }
        return .init(name: row.row, date: key.date, amount: key.amount)
    }

    mutating func stage(_ key: Key, source: String, row: String) {
        staged[key, default: []].append((source, row))
    }
}

extension NativeImportEvaluation {
    private struct QIFTransfer: Hashable {
        let source: NativeImportAccountRef
        let destination: NativeImportAccountRef
        let date: FinancialDate
        let amount: Money
    }

    func pairTransfers(_ rows: inout [NativeImportRow], generation: Int) {
        var outgoing = [QIFTransfer: [Int]]()
        var incoming = [QIFTransfer: [Int]]()
        for (index, row) in rows.enumerated() {
            guard case .account(let other) = row.transfer, let account = row.account,
                let date = row.date, let amount = row.amount
            else { continue }
            let key = QIFTransfer(
                source: row.isIncome ? other : account, destination: row.isIncome ? account : other,
                date: date, amount: amount)
            if row.isIncome {
                incoming[key, default: []].append(index)
            } else {
                outgoing[key, default: []].append(index)
            }
        }
        for (key, debits) in outgoing {
            for (debit, credit) in zip(debits, incoming[key] ?? []) {
                let posted = [debit, credit].contains { index in
                    let id = NativeImportIdentity.event(
                        space: book.spaceID, file: file, row: rows[index].id, generation: generation)
                    return events[id] != nil
                }
                if posted {
                    for index in [debit, credit] where rows[index].state == .ready {
                        rows[index].state = .duplicate
                    }
                } else if rows[debit].state == .ready, rows[credit].state == .ready,
                    !settings.keptDuplicates.contains(rows[credit].id)
                {
                    rows[credit].state = .possibleDuplicate(
                        .init(name: rows[debit].id, date: key.date, amount: key.amount))
                }
            }
        }
    }
}
