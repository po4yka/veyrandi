import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeWalletConfirmation {
    public static func prepare(
        _ capture: NativeWalletCapture, unit: ScopedReference<AccountUnit>,
        category: ScopedReference<VeyrandiCore.Category>?, read: FinancialEngineRead,
        stamp: (deviceID: UUID, instant: Date)
    ) throws -> NativeEntryPrepared {
        guard capture.state == .pending, let day = capture.day else {
            throw DomainValidationError.invalidState("wallet capture")
        }
        let book = read.ledger
        guard recorded(capture, in: book) == nil else { throw DomainValidationError.conflict }
        var draft = try NativeEntryDraft(
            id: UUID(), spaceID: book.spaceID, kind: .expense, inputLocaleIdentifier: Locale.current.identifier,
            amountText: "", receivedText: "", feeText: "", rateText: "", source: unit, destination: nil,
            category: category, date: day, note: "", operationID: UUID(),
            eventID: eventID(of: capture, in: book.spaceID), componentID: .init(), classificationID: .init(),
            feeID: .init(), sourceMovementID: .init(), destinationMovementID: .init(), feeMovementID: .init())
        draft.amountCurrency = capture.amount.currency
        let merchant = capture.merchant.lowercased()
        let payee = book.catalog.counterparties.first { $0.metadata.state.isActive && $0.name.lowercased() == merchant }
        if let payee {
            draft.counterparty = .init(spaceID: book.spaceID, id: payee.id)
        } else {
            draft.note = capture.merchant
        }
        draft.ruleChoiceConfirmed = true
        return try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: capture.amount), read: read, deviceID: stamp.deviceID, instant: stamp.instant)
    }

    public static func eventID(of capture: NativeWalletCapture, in spaceID: SpaceID) -> EntityID<LedgerEvent> {
        let digest = SHA256.hash(data: Data("wallet|\(spaceID.rawValue.uuidString)|\(capture.id)".utf8))
        var bytes = Array(digest.prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        let value = (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7], bytes[8], bytes[9],
            bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        )
        return .init(UUID(uuid: value))
    }

    public static func recorded(_ capture: NativeWalletCapture, in book: LedgerBook) -> EntityID<LedgerEvent>? {
        let id = eventID(of: capture, in: book.spaceID)
        return book.events.contains { $0.id == id } ? id : nil
    }

    public static func suggestedUnit(for capture: NativeWalletCapture, book: LedgerBook) -> AccountUnit? {
        let units = book.units.filter { $0.metadata.state.isActive && $0.currency == capture.amount.currency }
        let card = capture.card.lowercased()
        let named = units.first { unit in
            book.accounts.first { $0.id == unit.account.id }?.name.lowercased() == card
        }
        if !card.isEmpty, let named {
            return named
        }
        return units.count == 1 ? units.first : nil
    }
}
