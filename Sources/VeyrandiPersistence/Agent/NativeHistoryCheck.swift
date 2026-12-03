import Foundation
import VeyrandiCore

struct NativeHistoryCheck {
    let content: NativeHistoryContent
    let evaluation: NativeHistoryEvaluation

    init(_ content: NativeHistoryContent, book: LedgerBook) throws(NativeAgentToolError) {
        self.content = content
        evaluation = try NativeHistoryEvaluation(
            header: content.header, rows: content.rows, decision: content.decision, book: book)
    }

    func json() throws(NativeAgentToolError) -> NativeAgentJSON {
        do {
            return [
                "importId": NativeAgentValue.id(content.header.id), "state": .string(content.state.rawValue),
                "months": months, "totals": try totals(), "notIncluded": notIncluded, "emptyMonths": emptyMonths,
                "balances": .array(try content.header.sources.map(balance)),
                "capital": .array(content.capital.map { ["date": .string($0.date)] }),
            ]
        } catch let error as NativeAgentToolError {
            throw error
        } catch {
            throw NativeAgentToolError(.unavailable, "The totals of the import could not be calculated.")
        }
    }

    private var months: NativeAgentJSON {
        var counts: [String: [String: Int]] = [:]
        for row in content.rows {
            counts[row.source, default: [:]][String(row.date.prefix(7)), default: 0] += 1
        }
        return .array(
            counts.keys.sorted().flatMap { source in
                (counts[source] ?? [:]).sorted { $0.key < $1.key }.map { month, count -> NativeAgentJSON in
                    ["source": .string(source), "month": .string(month), "rows": .integer(count)]
                }
            })
    }

    private func totals() throws -> NativeAgentJSON {
        let sheet = NativeHistorySheet(header: content.header, book: evaluation.book)
        var sums: [[String]: Money] = [:]
        for row in content.rows where evaluation.isIncluded(row) {
            let category = row.category.flatMap(sheet.categoryName) ?? ""
            let money = try Money(row.amount, currency: Currency(code: row.currency))
            let key = [category, row.currency, row.kind]
            sums[key] = try sums[key].map { try $0.adding(money) } ?? money
        }
        return .array(
            sums.keys.sorted { $0.lexicographicallyPrecedes($1) }.compactMap { key -> NativeAgentJSON? in
                guard let money = sums[key] else { return nil }
                return [
                    "category": key[0].isEmpty ? .null : .string(key[0]), "kind": .string(key[2]),
                    "total": NativeAgentValue.money(money),
                ]
            })
    }

    private var notIncluded: NativeAgentJSON {
        .array(content.rows.filter { !evaluation.isIncluded($0) }.map(evaluation.json))
    }

    private var emptyMonths: NativeAgentJSON {
        .array(
            content.header.sources.compactMap { source -> NativeAgentJSON? in
                guard let from = source.firstMonth.flatMap(NativeHistoryMonth.init),
                    let last = source.lastMonth.flatMap(NativeHistoryMonth.init)
                else { return nil }
                let filled = Set(content.rows.filter { $0.source == source.label }.map { String($0.date.prefix(7)) })
                var empty: [NativeAgentJSON] = []
                var month = from
                while month <= last {
                    if !filled.contains(month.text) { empty.append(.string(month.text)) }
                    month = month.next
                }
                return ["source": .string(source.label), "months": .array(empty)]
            })
    }

    private func balance(_ source: NativeHistoryImport.Source) throws -> NativeAgentJSON {
        guard let code = source.currency, let opening = source.openingBalance, let closing = source.closingBalance
        else {
            return ["source": .string(source.label), "available": false]
        }
        let currency = try Currency(code: code)
        var net = Money(ExactDecimal.zero, currency: currency)
        for row in content.rows where row.source == source.label && row.currency == code {
            let money = try Money(row.amount, currency: currency)
            if row.account == source.account {
                net = try row.kind == "income" ? net.adding(money) : net.subtracting(money)
            } else if row.toAccount == source.account {
                net = try net.adding(money)
            }
        }
        let change = try Money(closing, currency: currency).subtracting(Money(opening, currency: currency))
        let difference = try change.subtracting(net)
        return [
            "source": .string(source.label), "available": true, "explained": .bool(difference.amount.isZero),
            "difference": NativeAgentValue.money(difference.amount.isNegative ? difference.negated() : difference),
        ]
    }
}
