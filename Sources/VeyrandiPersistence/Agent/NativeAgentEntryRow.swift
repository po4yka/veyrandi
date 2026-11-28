import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeAgentEntryRow {
    let draft: NativeEntryDraft
    let amounts: NativeEntryAmounts

    init(_ row: NativeAgentJSON, book: LedgerBook) throws(NativeAgentRowFailure) {
        guard let kind = row["kind"]?.text.flatMap(NativeEntryKind.init(rawValue:)), kind != .refund else {
            throw NativeAgentRowFailure(field: "kind", reason: "The kind is expense, income, or transfer.")
        }
        guard let date = row["date"]?.text.flatMap(NativeAgentValue.day) else {
            throw NativeAgentRowFailure(field: "date", reason: "The date has the form YYYY-MM-DD.")
        }
        let source = try Self.unit(row, account: "account", currency: "currency", book: book)
        guard let text = row["amount"]?.text, let amount = Money(exactly: text, currency: source.currency),
            (try? amount.requirePositive()) != nil, (try? amount.requireEntryPrecision()) != nil
        else {
            throw NativeAgentRowFailure(
                field: "amount",
                reason: "The amount is a positive decimal string with at most "
                    + "\(source.currency.minorUnits) decimals, such as 12.50.")
        }
        var draft = NativeEntryDraft(
            spaceID: book.spaceID, date: date, kind: kind, inputLocaleIdentifier: "en_US_POSIX")
        draft.amountText = text
        draft.source = .init(spaceID: book.spaceID, id: source.id)
        draft.note = row["note"]?.text ?? ""
        draft.excludedFromReports = row["excludeFromReports"] == true
        draft.ruleChoiceConfirmed = true
        draft.category = try Self.reference(row, "category", book: book)
        draft.counterparty = try Self.reference(row, "counterparty", book: book)
        for item in row["tags"]?.items ?? [] {
            guard let id = item.text.flatMap(UUID.init(uuidString:)) else {
                throw NativeAgentRowFailure(field: "tags", reason: "Each tag is an identifier.")
            }
            draft.tags.insert(.init(spaceID: book.spaceID, id: .init(id)))
        }
        var received: Money?
        var rate: ExchangeRateBasis?
        if kind == .transfer {
            let destination = try Self.unit(row, account: "toAccount", currency: "toCurrency", book: book)
            draft.destination = .init(spaceID: book.spaceID, id: destination.id)
            received = try Self.received(row, from: source, to: destination)
            if let received, destination.currency != source.currency {
                rate = try Self.rate(row, draft: &draft, sent: amount, received: received)
            }
        }
        self.draft = draft
        amounts = NativeEntryAmounts(amount: amount, received: received, rate: rate)
    }

    private static func rate(_ row: NativeAgentJSON, draft: inout NativeEntryDraft, sent: Money, received: Money)
        throws(NativeAgentRowFailure) -> ExchangeRateBasis
    {
        do {
            draft.rateText =
                try row["rate"]?.text
                ?? ExactRational(received.amount).divided(by: ExactRational(sent.amount))
                .quantized(using: .init(scale: 12)).value.canonicalString
            return try NativeEntryRate.basis(
                for: draft, source: sent.currency, destination: received.currency, rates: [],
                locale: Locale(identifier: "en_US_POSIX"))
        } catch {
            throw NativeAgentRowFailure(
                field: "rate", reason: "The rate is a positive decimal string: second currency for one of the first.")
        }
    }

    private static func received(_ row: NativeAgentJSON, from source: AccountUnit, to destination: AccountUnit)
        throws(NativeAgentRowFailure) -> Money?
    {
        guard let text = row["received"]?.text else {
            guard destination.currency == source.currency else {
                throw NativeAgentRowFailure(
                    field: "received",
                    reason: "A transfer between two currencies needs the amount that the second account received.")
            }
            return nil
        }
        guard let money = Money(exactly: text, currency: destination.currency) else {
            throw NativeAgentRowFailure(field: "received", reason: "The received amount is a decimal string.")
        }
        return money
    }

    private static func reference<Entity>(_ row: NativeAgentJSON, _ field: String, book: LedgerBook)
        throws(NativeAgentRowFailure) -> ScopedReference<Entity>?
    {
        guard let value = row[field], value != .null else { return nil }
        guard let id = value.text.flatMap(UUID.init(uuidString:)) else {
            throw NativeAgentRowFailure(field: field, reason: "The \(field) is an identifier.")
        }
        return .init(spaceID: book.spaceID, id: .init(id))
    }

    private static func unit(_ row: NativeAgentJSON, account: String, currency: String, book: LedgerBook)
        throws(NativeAgentRowFailure) -> AccountUnit
    {
        guard let id = row[account]?.text.flatMap(UUID.init(uuidString:)),
            book.accounts.contains(where: { $0.id.rawValue == id && $0.metadata.state.isActive })
        else { throw NativeAgentRowFailure(field: account, reason: "The \(account) is an active account of the book.") }
        let units = book.units.filter { $0.account.id.rawValue == id && $0.metadata.state.isActive }
        let code = row[currency]?.text
        guard
            let unit = units.first(where: { $0.currency.code == code })
                ?? (code == nil && units.count == 1 ? units[0] : nil)
        else {
            let codes = units.map(\.currency.code).sorted().joined(separator: ", ")
            throw NativeAgentRowFailure(field: currency, reason: "The account holds these currencies: \(codes).")
        }
        return unit
    }
}
