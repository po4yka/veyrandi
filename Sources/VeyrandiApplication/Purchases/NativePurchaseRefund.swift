import CryptoKit
public import Foundation
public import VeyrandiCore

/// Records a refund of an expense as its own record (F-263, F-207): a refund part that returns money to the account
/// of the expense, with the payee and the category of the expense. The expense stays as it was.
public enum NativePurchaseRefund {
    /// The part of the purchase that is not refunded yet, after the active refund records in `earlier`.
    public static func remaining(
        of expense: LedgerEvent, earlier: [EntityID<LedgerEvent>], in book: LedgerBook
    ) throws -> Money? {
        guard let original = expense.components.first(where: { $0.purpose == .expense })?.amount else { return nil }
        var left = original.amount
        let ids = Set(earlier)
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
        let category = expense.content.classifications.first { $0.component.id == original.id }?.category
        let splits =
            try category.map {
                [try ClassificationSplit(metadata: metadata, component: reference, amount: amount, category: $0)]
            } ?? []
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [credit], classifications: splits,
                annotations: .init(note: expense.content.annotations.note, conversionRates: rate.map { [$0] } ?? [])))
        let payload = [
            book.spaceID.rawValue.uuidString, expense.id.rawValue.uuidString, event.id.rawValue.uuidString,
            amount.amount.canonicalString, amount.currency.code, "\(day.year)-\(day.month)-\(day.day)",
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.event(event)], authorDeviceID: stamp.deviceID,
            detailedHistory: true)
        _ = try book.applying(command, at: stamp.instant)
        return command
    }
}
