import Foundation
public import VeyrandiCore

public struct NativeImportBalanceLine: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let before: Money?
    public let after: Money
}

extension NativeImportPreview {
    public var possibleDuplicateCount: Int {
        rows.filter { if case .possibleDuplicate = $0.state { true } else { false } }.count
    }

    public func balanceLines(book: LedgerBook, asOf cutoff: FinancialDate) -> [NativeImportBalanceLine] {
        var units: [AccountUnit] = []
        for row in readyRows {
            if case .existing(let unit) = row.account, !units.contains(where: { $0.id == unit.id }) {
                units.append(unit)
            }
        }
        let existing = units.compactMap { unit -> NativeImportBalanceLine? in
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            guard
                let opening = book.openings.first(where: {
                    $0.accountUnit == reference && $0.metadata.state.hasFinancialEffect
                })
            else { return nil }
            let basis: BalanceBasis?
            do {
                basis = try book.balance(for: reference, asOf: cutoff).basis
            } catch {
                NativeFailureLog.record("import balance preview", error)
                return nil
            }
            guard case .anchored(let before)? = basis,
                let after = total(
                    before, from: opening.date, to: cutoff,
                    rows: readyRows.filter {
                        if case .existing(let other) = $0.account { other.id == unit.id } else { false }
                    })
            else { return nil }
            let name = book.accounts.first { $0.id == unit.account.id }?.name ?? ""
            return .init(id: unit.id.rawValue.uuidString, name: name, before: before, after: after)
        }
        let created = createdAccounts.compactMap { plan -> NativeImportBalanceLine? in
            guard let currency = plan.currency, let opening = plan.openingDate, cutoff >= opening,
                let after = total(
                    Money(.zero, currency: currency), from: opening, to: cutoff,
                    rows: readyRows.filter { $0.account == .planned(plan.key) })
            else { return nil }
            return .init(id: plan.key, name: plan.name, before: nil, after: after)
        }
        return existing + created
    }

    private func total(
        _ start: Money, from opening: FinancialDate, to cutoff: FinancialDate, rows: [NativeImportRow]
    ) -> Money? {
        var total = start
        for row in rows {
            guard let date = row.date, date >= opening, date <= cutoff, let amount = row.amount else { continue }
            do {
                total = try total.adding(row.isIncome ? amount : amount.negated())
            } catch {
                NativeFailureLog.record("import balance total", error)
                return nil
            }
        }
        return total
    }
}
