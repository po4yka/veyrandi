import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeShoppingCheckoutFlow {
    public enum Resolution: Hashable, Sendable {
        case recorded
        case notRecorded
    }

    public enum InputError: Error, Hashable, Sendable {
        case alreadyRecorded
        case futureDate
        case account
        case amount
        case category
    }

    public struct Input: Hashable, Sendable {
        public var amount: Money
        public var unit: EntityID<AccountUnit>
        public var date: FinancialDate
        public var category: EntityID<VeyrandiCore.Category>?

        public init(
            amount: Money, unit: EntityID<AccountUnit>, date: FinancialDate,
            category: EntityID<VeyrandiCore.Category>? = nil
        ) {
            self.amount = amount
            self.unit = unit
            self.date = date
            self.category = category
        }
    }

    public static func check(
        _ input: Input, list: NativeShoppingList, book: LedgerBook, today: FinancialDate
    ) throws(InputError) {
        guard list.recordedCheckout == nil else { throw .alreadyRecorded }
        let reversed = Set(list.checkouts.map(\.eventID))
        guard !book.events.contains(where: { reversed.contains($0.id) && $0.metadata.state.hasFinancialEffect }) else {
            throw .alreadyRecorded
        }
        guard input.date <= today else { throw .futureDate }
        guard let unit = book.units.first(where: { $0.id == input.unit }), unit.metadata.state.isActive,
            unit.currency == input.amount.currency
        else { throw .account }
        guard input.amount.isPositive, (try? input.amount.requireEntryPrecision()) != nil else { throw .amount }
        if let category = input.category {
            guard
                book.catalog.categories.contains(where: {
                    $0.id == category && $0.metadata.state.isActive && $0.applicability != .income
                })
            else { throw .category }
        }
    }

    public static func command(
        for checkout: NativeShoppingCheckout, list: NativeShoppingList, category: EntityID<VeyrandiCore.Category>?,
        book: LedgerBook, stamp: (deviceID: UUID, today: FinancialDate)
    ) throws -> LedgerCommand {
        guard checkout.state == .pending else { throw DomainValidationError.invalidState("shopping checkout") }
        let deviceID = stamp.deviceID
        do {
            try check(
                .init(amount: checkout.amount, unit: checkout.unit, date: checkout.date, category: category),
                list: list, book: book, today: max(stamp.today, checkout.date))
        } catch { throw DomainValidationError.invalidValue("shopping checkout") }
        guard let unit = book.units.first(where: { $0.id == checkout.unit }) else {
            throw DomainValidationError.missingReference("checkout account")
        }
        let instant = checkout.createdAt
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: checkout.amount)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let debit = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: checkout.amount.negated())
        let split = try category.map {
            try ClassificationSplit(
                metadata: metadata, component: reference, amount: checkout.amount,
                category: .init(spaceID: book.spaceID, id: $0))
        }
        let event = try LedgerEvent(
            id: checkout.eventID, metadata: metadata,
            dates: .init(financialDate: checkout.date, recordedAt: instant),
            content: .init(
                components: [component], movements: [debit], classifications: split.map { [$0] } ?? [],
                annotations: .init(note: list.name)))
        let day = checkout.date
        let payload = [
            "shopping-checkout", book.spaceID.rawValue.uuidString, list.id.uuidString, checkout.id.uuidString,
            checkout.eventID.rawValue.uuidString, checkout.amount.amount.canonicalString, checkout.amount.currency.code,
            checkout.unit.rawValue.uuidString, "\(day.year)-\(day.month)-\(day.day)",
            category?.rawValue.uuidString ?? "", deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: checkout.operationID, payloadDigest: digest), operations: [.event(event)],
            authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }

    public static func resolution(of checkout: NativeShoppingCheckout, in book: LedgerBook) -> Resolution {
        book.events.contains { $0.id == checkout.eventID } ? .recorded : .notRecorded
    }
}

extension NativeLifeBook {
    public mutating func beginCheckout(_ checkout: NativeShoppingCheckout, listID: UUID) throws {
        let index = try shoppingIndex(listID)
        guard shoppingLists[index].pendingCheckout == nil, shoppingLists[index].recordedCheckout == nil,
            checkout.state == .pending
        else { throw DomainValidationError.invalidState("shopping checkout") }
        shoppingLists[index].pendingCheckout = checkout
    }

    public mutating func completeCheckout(listID: UUID) throws {
        let index = try shoppingIndex(listID)
        guard var checkout = shoppingLists[index].pendingCheckout else {
            throw DomainValidationError.invalidState("no pending shopping checkout")
        }
        checkout.state = .recorded
        shoppingLists[index].pendingCheckout = nil
        shoppingLists[index].checkouts.append(checkout)
    }

    public mutating func discardPendingCheckout(listID: UUID) throws {
        shoppingLists[try shoppingIndex(listID)].pendingCheckout = nil
    }

    public mutating func reverseCheckout(_ checkoutID: UUID, listID: UUID, reason: String, at instant: Date) throws {
        let index = try shoppingIndex(listID)
        guard let position = shoppingLists[index].checkouts.firstIndex(where: { $0.id == checkoutID }),
            shoppingLists[index].checkouts[position].state == .recorded
        else { throw DomainValidationError.invalidState("shopping checkout") }
        guard let trimmed = DomainText.label(reason, maximumLength: 200) else {
            throw DomainValidationError.invalidValue("checkout correction reason")
        }
        shoppingLists[index].checkouts[position].state = .reversed(reason: trimmed, at: instant)
    }

    private func shoppingIndex(_ listID: UUID) throws -> Int {
        guard let index = shoppingLists.firstIndex(where: { $0.id == listID }) else {
            throw DomainValidationError.missingReference("shopping list")
        }
        return index
    }
}
