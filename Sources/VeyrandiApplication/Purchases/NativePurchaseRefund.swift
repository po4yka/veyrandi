import CryptoKit
public import Foundation
public import VeyrandiCore

/// Records a refund of an expense as its own record (F-263, F-207): a refund part that returns money to the account
/// of the expense, with the payee and the category of the expense. The expense stays as it was.
public enum NativePurchaseRefund {
    public static func prepare(
        of expense: LedgerEvent, amount: Money, on day: FinancialDate, read: FinancialEngineRead,
        stamp: (deviceID: UUID, instant: Date)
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
        guard amount.amount <= original.amount.amount, day >= expense.dates.financialDate else {
            throw DomainValidationError.invalidValue("refund amount or date")
        }
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: stamp.instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .refund, amount: amount, counterparty: original.counterparty)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let credit = try AccountMovement(metadata: metadata, component: reference, unit: unit, amount: amount)
        let category = expense.content.classifications.first { $0.component.id == original.id }?.category
        let splits = try category.map {
            [try ClassificationSplit(metadata: metadata, component: reference, amount: amount, category: $0)]
        } ?? []
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [credit], classifications: splits,
                annotations: .init(note: expense.content.annotations.note)))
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
