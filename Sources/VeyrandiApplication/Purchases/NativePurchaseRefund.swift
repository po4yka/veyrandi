import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativePurchaseRefund {
    private static let derivedScale = 12
    private static let maximumScale = 30

    public static func canRefund(_ event: LedgerEvent) -> Bool {
        guard event.metadata.state.isActive, event.content.annotations.settles == nil,
            event.content.annotations.transferTopology == .local,
            let expense = event.components.first(where: { $0.purpose == .expense })
        else { return false }
        return event.movements.contains { $0.component.id == expense.id }
    }

    public static func creditCurrency(of expense: LedgerEvent, in book: LedgerBook) -> Currency? {
        guard let original = expense.components.first(where: { $0.purpose == .expense }),
            let movement = expense.content.movements.first(where: { $0.component.id == original.id }),
            movement.amount.currency != original.amount.currency
        else { return nil }
        return movement.amount.currency
    }

    public static func rateDifference(
        of expense: LedgerEvent, amount: Money, credited: Money, in book: LedgerBook
    ) throws -> Money? {
        guard let currency = creditCurrency(of: expense, in: book) else { return nil }
        try credited.require(currency: currency)
        let pair = CurrencyPair(source: amount.currency, destination: currency)
        guard let rate = expense.content.conversionRates.first(where: { $0.pair == pair }) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        return try credited.subtracting(MoneyCalculations.converted(amount, using: rate).money)
    }

    public static func shares(
        of expense: LedgerEvent, amount: Money, refunded: Money? = nil
    ) throws -> [NativeRecordSplitPart] {
        guard let original = expense.components.first(where: { $0.purpose == .expense }) else { return [] }
        let parts = expense.content.classifications.filter { $0.component.id == original.id }
        guard parts.count > 1 else { return [.init(amount: amount, category: parts.first?.category)] }
        let weights = try parts.map { try WeightedShare(recipientID: $0.id.rawValue, weight: $0.amount.amount) }
        let total = try amount.adding(refunded ?? Money(.zero, currency: amount.currency))
        let after = try MoneyAllocator.allocate(total, shares: weights)
        var values = after.map(\.amount)
        if let refunded, !refunded.isZero {
            let before = try MoneyAllocator.allocate(refunded, shares: weights)
            let difference = try zip(after, before).map { try $0.amount.subtracting($1.amount) }
            values =
                difference.contains(where: \.isNegative)
                ? try MoneyAllocator.allocate(amount, shares: weights).map(\.amount) : difference
        }
        return zip(parts, values).compactMap { part, value in
            value.isPositive ? .init(amount: value, category: part.category) : nil
        }
    }

    static func requireEdit(
        of purchase: LedgerEvent, isExpense: Bool, amount: Money, unit: ScopedReference<AccountUnit>?,
        in book: LedgerBook
    ) throws {
        guard let original = purchase.components.first(where: { $0.purpose == .expense })?.amount,
            let left = try remaining(of: purchase, in: book), left != original
        else { return }
        let refunded = try original.subtracting(left)
        guard isExpense, unit == purchase.movements.first?.accountUnit, amount.currency == original.currency,
            amount.amount >= min(original.amount, refunded.amount)
        else { throw DomainValidationError.invalidValue("refund amount or date") }
    }

    public static func remaining(
        of expense: LedgerEvent, earlier: [EntityID<LedgerEvent>] = [], in book: LedgerBook
    ) throws -> Money? {
        guard let component = expense.components.first(where: { $0.purpose == .expense }) else { return nil }
        var left = component.amount
        let manuallyLinked = Set(earlier)
        for event in book.events where event.metadata.state.hasFinancialEffect {
            let allocations = event.content.annotations.refundLinks
            for link in allocations where link.purchase?.id == component.id && link.metadata.state.hasFinancialEffect {
                if let covered = link.allocation.coverageBasis { left = try left.subtracting(covered.purchaseMoney) }
            }
            if allocations.isEmpty,
                manuallyLinked.contains(event.id) || event.content.annotations.settles?.id == expense.id
            {
                for part in event.components where part.purpose == .refund && part.amount.currency == left.currency {
                    left = try left.subtracting(part.amount)
                }
            }
        }
        return left
    }

    public static func prepare(  // swiftlint:disable:this function_parameter_count
        of expense: LedgerEvent, amount: Money, credited: Money? = nil, parts: [NativeRecordSplitPart]? = nil,
        on day: FinancialDate, read: FinancialEngineRead, stamp: (deviceID: UUID, instant: Date),
        earlier: [EntityID<LedgerEvent>] = [], allocations: [NativeRefundPurchaseAllocation]? = nil
    ) throws -> LedgerCommand {
        let book = read.ledger
        guard canRefund(expense), book.events.contains(expense),
            let original = expense.components.first(where: { $0.purpose == .expense }),
            let movement = expense.content.movements.first(where: { $0.component.id == original.id }),
            let unit = book.units.first(where: { $0.id == movement.accountUnit.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("refund source") }
        try amount.require(currency: original.amount.currency)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        let left = try remaining(of: expense, earlier: earlier, in: book)?.amount ?? .zero
        guard allocations != nil || amount.amount <= left, day >= expense.dates.financialDate else {
            throw DomainValidationError.invalidValue("refund amount or date")
        }
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: stamp.instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .refund, amount: amount, counterparty: original.counterparty)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let coverage =
            try allocations ?? [
                .init(purchase: expense.id, refundAmount: amount, covered: .init(purchaseMoney: amount))
            ]
        let links = try NativeRefundPurchaseAllocation.links(coverage, in: book, component: component, on: day)
        let returned = try returnedMoney(amount, credited: credited, currency: unit.currency, on: day)
        let credit = try AccountMovement(metadata: metadata, component: reference, unit: unit, amount: returned.money)
        let splits = try classifications(
            parts ?? allocationParts(coverage, total: amount, book: book), amount: amount, component: reference,
            metadata: metadata, purchases: Set(coverage.map(\.purchase)), book: book)
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [credit], classifications: splits,
                annotations: .init(
                    note: expense.content.annotations.note, conversionRates: returned.rate.map { [$0] } ?? [],
                    place: expense.content.annotations.place,
                    refundLinks: links)))
        let terms =
            [credited?.amount.canonicalString ?? ""]
            + splits.flatMap { [$0.amount.amount.canonicalString, $0.category?.id.rawValue.uuidString ?? ""] }
        let digest = try digest(
            of: event, refunding: expense, amount: amount, day: day, stamp: stamp,
            terms: terms + links.flatMap(coverageTerms))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.event(event)], authorDeviceID: stamp.deviceID,
            detailedHistory: true)
        _ = try book.applying(command, at: stamp.instant)
        return command
    }

    static func returnedMoney(
        _ amount: Money, credited: Money?, currency: Currency, on day: FinancialDate
    ) throws -> (money: Money, rate: ExchangeRateBasis?) {
        guard amount.currency != currency else {
            guard credited == nil else { throw DomainValidationError.invalidValue("credited amount") }
            return (amount, nil)
        }
        guard let credited else { throw DomainValidationError.missingReference("credited amount") }
        try credited.require(currency: currency)
        try credited.requirePositive()
        try credited.requireEntryPrecision()
        let exact = try ExactRational(credited.amount).divided(by: ExactRational(amount.amount))
        for scale in derivedScale...maximumScale {
            let value = try exact.quantized(using: DecimalQuantization(scale: scale)).value
            guard value.isPositive else { continue }
            let rate = try ExchangeRateBasis(
                pair: .init(source: amount.currency, destination: currency), rate: value,
                provenance: .init(source: "Credited amount", date: day, manualOverride: true))
            if try MoneyCalculations.converted(amount, using: rate).money == credited { return (credited, rate) }
        }
        throw DomainValidationError.invalidValue("credited amount")
    }

    private static func classifications(  // swiftlint:disable:this function_parameter_count
        _ parts: [NativeRecordSplitPart], amount: Money, component: ScopedReference<EventComponent>,
        metadata: RecordMetadata, purchases: Set<EntityID<LedgerEvent>>, book: LedgerBook
    ) throws -> [ClassificationSplit] {
        guard parts.allSatisfy({ $0.transfer == nil }),
            try parts.reduce(Money(.zero, currency: amount.currency), { try $0.adding($1.amount) }) == amount
        else { throw DomainValidationError.invalidValue("refund parts") }
        for category in parts.compactMap(\.category) {
            try category.require(spaceID: book.spaceID)
            let ofPurchase = book.events.contains {
                purchases.contains($0.id) && $0.content.classifications.contains { $0.category?.id == category.id }
            }
            guard
                book.catalog.categories.contains(where: {
                    $0.id == category.id && ($0.metadata.state.isActive || ofPurchase)
                })
            else { throw DomainValidationError.missingReference("refund category") }
        }
        if parts.count == 1, parts[0].category == nil { return [] }
        return try parts.map {
            try ClassificationSplit(
                metadata: metadata, component: component, amount: $0.amount, category: $0.category, note: $0.note)
        }
    }

    private static func coverageTerms(_ link: RefundLink) -> [String] {
        [
            link.id.rawValue.uuidString, link.purchase?.id.rawValue.uuidString ?? "",
            link.amount.amount.canonicalString,
            link.allocation.coverageBasis?.purchaseMoney.amount.canonicalString ?? "",
        ]
    }

    private static func digest(  // swiftlint:disable:this function_parameter_count
        of event: LedgerEvent, refunding expense: LedgerEvent, amount: Money, day: FinancialDate,
        stamp: (deviceID: UUID, instant: Date), terms: [String]
    ) throws -> String {
        let base = [
            event.metadata.spaceID.rawValue.uuidString, expense.id.rawValue.uuidString, event.id.rawValue.uuidString,
            amount.amount.canonicalString, amount.currency.code, "\(day.year)-\(day.month)-\(day.day)",
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ]
        let payload = base + terms
        return SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
    }
}
