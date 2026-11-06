import CryptoKit
public import Foundation
public import VeyrandiCore

/// Records a refund of an expense as its own record (F-263, F-207): a refund part that returns money to the account
/// of the expense, with the payee and the category of the expense. The expense stays as it was.
public enum NativePurchaseRefund {
    /// An expense record can take a refund. A refund, transfer or deposit record cannot. A purchase in another
    /// currency cannot either: no accepted rule converts its refund to the account currency.
    public static func canRefund(_ event: LedgerEvent) -> Bool {
        guard event.metadata.state.isActive, event.content.annotations.settles == nil,
            event.content.annotations.transferTopology == .local,
            let expense = event.components.first(where: { $0.purpose == .expense })
        else { return false }
        return event.movements.contains {
            $0.component.id == expense.id && $0.amount.currency == expense.amount.currency
        }
    }

    /// A purchase with refunds stays an expense on its account, at or above the refunded amount.
    static func requireEdit(
        of purchase: LedgerEvent, isExpense: Bool, amount: Money, unit: ScopedReference<AccountUnit>?,
        in book: LedgerBook
    ) throws {
        guard let original = purchase.components.first(where: { $0.purpose == .expense })?.amount,
            let left = try remaining(of: purchase, in: book), left != original
        else { return }
        let refunded = try original.subtracting(left)
        guard isExpense, unit == purchase.movements.first?.accountUnit, amount.currency == original.currency,
            try !amount.subtracting(refunded).isNegative
        else { throw DomainValidationError.invalidValue("refund amount or date") }
    }

    /// The part of the purchase that is not refunded yet, after its linked refunds and the records in `earlier`.
    public static func remaining(
        of expense: LedgerEvent, earlier: [EntityID<LedgerEvent>] = [], in book: LedgerBook
    ) throws -> Money? {
        guard let original = expense.components.first(where: { $0.purpose == .expense })?.amount else { return nil }
        var left = original.amount
        let ids = Set(earlier).union(book.linkedRecords(of: expense.id).map(\.id))
        for event in book.events where ids.contains(event.id) && event.metadata.state.hasFinancialEffect {
            for part in event.components where part.purpose == .refund && part.amount.currency == original.currency {
                left = try left.subtracting(part.amount.amount)
            }
        }
        return Money(left, currency: original.currency)
    }

    /// `earlier` lists the refund records already added for this purchase; their sum and `amount` stay within it.
    public static func prepare(  // swiftlint:disable:this function_parameter_count
        of expense: LedgerEvent, amount: Money, on day: FinancialDate, read: FinancialEngineRead,
        stamp: (deviceID: UUID, instant: Date), earlier: [EntityID<LedgerEvent>] = []
    ) throws -> LedgerCommand {
        let book = read.ledger
        guard expense.metadata.state.isActive, book.events.contains(where: { $0.id == expense.id }),
            let original = expense.components.first(where: { $0.purpose == .expense }),
            let movement = expense.content.movements.first(where: { $0.component.id == original.id }),
            let unit = book.units.first(where: { $0.id == movement.accountUnit.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("refund source") }
        try amount.require(currency: original.amount.currency)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        let left = try remaining(of: expense, earlier: earlier, in: book)?.amount ?? .zero
        guard amount.amount <= left, day >= expense.dates.financialDate else {
            throw DomainValidationError.invalidValue("refund amount or date")
        }
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: stamp.instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .refund, amount: amount, counterparty: original.counterparty)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        // A foreign purchase returns at its own accepted rate; a refund has no other rate to accept.
        let rate = expense.content.conversionRates.first {
            $0.pair == CurrencyPair(source: amount.currency, destination: unit.currency)
        }
        guard rate != nil || amount.currency == unit.currency else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        let credit = try AccountMovement(
            metadata: metadata, component: reference, unit: unit,
            amount: try rate.map { try MoneyCalculations.converted(amount, using: $0).money } ?? amount)
        // A split purchase has no single category, so the refund of it starts without one.
        let parts = expense.content.classifications.filter { $0.component.id == original.id }
        let category = parts.count == 1 ? parts.first?.category : nil
        let splits =
            try category.map {
                [try ClassificationSplit(metadata: metadata, component: reference, amount: amount, category: $0)]
            } ?? []
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [credit], classifications: splits,
                annotations: .init(
                    note: expense.content.annotations.note, conversionRates: rate.map { [$0] } ?? [],
                    place: expense.content.annotations.place,
                    settles: .init(spaceID: book.spaceID, id: expense.id))))
        let digest = try digest(of: event, refunding: expense, amount: amount, day: day, stamp: stamp)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.event(event)], authorDeviceID: stamp.deviceID,
            detailedHistory: true)
        _ = try book.applying(command, at: stamp.instant)
        return command
    }

    private static func digest(
        of event: LedgerEvent, refunding expense: LedgerEvent, amount: Money, day: FinancialDate,
        stamp: (deviceID: UUID, instant: Date)
    ) throws -> String {
        let payload = [
            event.metadata.spaceID.rawValue.uuidString, expense.id.rawValue.uuidString, event.id.rawValue.uuidString,
            amount.amount.canonicalString, amount.currency.code, "\(day.year)-\(day.month)-\(day.day)",
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
    }
}
