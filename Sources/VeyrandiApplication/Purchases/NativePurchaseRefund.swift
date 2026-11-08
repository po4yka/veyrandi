import CryptoKit
public import Foundation
public import VeyrandiCore

/// Records a refund of an expense as its own record (F-263, F-207): a refund part that returns money to the account
/// of the expense, with the payee and the category shares of the expense. The expense stays as it was.
public enum NativePurchaseRefund {
    /// A quantized rate keeps this many digits; the credited amount must come back from it exactly.
    private static let derivedScale = 12
    /// The largest scale that an exact decimal keeps.
    private static let maximumScale = 30

    /// An expense record can take a refund. A refund, transfer or deposit record cannot.
    public static func canRefund(_ event: LedgerEvent) -> Bool {
        guard event.metadata.state.isActive, event.content.annotations.settles == nil,
            event.content.annotations.transferTopology == .local,
            let expense = event.components.first(where: { $0.purpose == .expense })
        else { return false }
        return event.movements.contains { $0.component.id == expense.id }
    }

    /// Owner decision 2026-11-08: a refund of a foreign purchase needs the amount that the bank credited, in the
    /// account currency. Nil when the purchase is in the account currency.
    public static func creditCurrency(of expense: LedgerEvent, in book: LedgerBook) -> Currency? {
        guard let original = expense.components.first(where: { $0.purpose == .expense }),
            let movement = expense.content.movements.first(where: { $0.component.id == original.id }),
            movement.amount.currency != original.amount.currency
        else { return nil }
        return movement.amount.currency
    }

    /// The credited amount minus what the purchase rate gives for `amount`: the gain (positive) or loss (negative)
    /// that stays on the purchase. Nil for a purchase in the account currency.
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

    /// Owner decision 2026-11-08: a refund takes the category shares of the purchase. `refunded` is the part of the
    /// purchase that earlier refunds returned. The shares of the refunded total, minus the shares of the earlier
    /// total, keep the sum of all refunds in the purchase shares, so small refunds do not drift to one part. Core
    /// allocation rounds each total to whole minor units. A share of zero is left out.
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
            // A largest remainder total can move one unit away from a part; that refund then splits on its own.
            values =
                difference.contains(where: \.isNegative)
                ? try MoneyAllocator.allocate(amount, shares: weights).map(\.amount) : difference
        }
        return zip(parts, values).compactMap { part, value in
            value.isPositive ? .init(amount: value, category: part.category) : nil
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
    /// A foreign purchase needs `credited`, the amount that the bank credited in the account currency. `parts`
    /// replaces the category shares of the purchase; nil keeps them.
    public static func prepare(  // swiftlint:disable:this function_parameter_count
        of expense: LedgerEvent, amount: Money, credited: Money? = nil, parts: [NativeRecordSplitPart]? = nil,
        on day: FinancialDate, read: FinancialEngineRead, stamp: (deviceID: UUID, instant: Date),
        earlier: [EntityID<LedgerEvent>] = []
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
        let refunded = try original.amount.subtracting(Money(left, currency: amount.currency))
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: stamp.instant)
        let component = try EventComponent(
            metadata: metadata, purpose: .refund, amount: amount, counterparty: original.counterparty)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let returned = try returnedMoney(amount, credited: credited, unit: unit, on: day)
        let credit = try AccountMovement(metadata: metadata, component: reference, unit: unit, amount: returned.money)
        let splits = try classifications(
            parts ?? shares(of: expense, amount: amount, refunded: refunded),
            amount: amount, component: reference, metadata: metadata, purchase: expense, book: book)
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [credit], classifications: splits,
                annotations: .init(
                    note: expense.content.annotations.note, conversionRates: returned.rate.map { [$0] } ?? [],
                    place: expense.content.annotations.place,
                    settles: .init(spaceID: book.spaceID, id: expense.id))))
        let terms =
            [credited?.amount.canonicalString ?? ""]
            + splits.flatMap { [$0.amount.amount.canonicalString, $0.category?.id.rawValue.uuidString ?? ""] }
        let digest = try digest(of: event, refunding: expense, amount: amount, day: day, stamp: stamp, terms: terms)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.event(event)], authorDeviceID: stamp.deviceID,
            detailedHistory: true)
        _ = try book.applying(command, at: stamp.instant)
        return command
    }

    /// The money that reaches the account. A foreign refund moves the credited amount, at the rate that the two
    /// amounts give; the rate must give back the credited amount exactly.
    private static func returnedMoney(
        _ amount: Money, credited: Money?, unit: AccountUnit, on day: FinancialDate
    ) throws -> (money: Money, rate: ExchangeRateBasis?) {
        guard amount.currency != unit.currency else {
            guard credited == nil else { throw DomainValidationError.invalidValue("credited amount") }
            return (amount, nil)
        }
        guard let credited else { throw DomainValidationError.missingReference("credited amount") }
        try credited.require(currency: unit.currency)
        try credited.requirePositive()
        try credited.requireEntryPrecision()
        // Twelve digits suit ordinary amounts; a large amount needs more digits before the credited amount returns.
        let exact = try ExactRational(credited.amount).divided(by: ExactRational(amount.amount))
        for scale in derivedScale...maximumScale {
            let value = try exact.quantized(using: DecimalQuantization(scale: scale)).value
            guard value.isPositive else { continue }
            let rate = try ExchangeRateBasis(
                pair: .init(source: amount.currency, destination: unit.currency), rate: value,
                provenance: .init(source: "Credited amount", date: day, manualOverride: true))
            if try MoneyCalculations.converted(amount, using: rate).money == credited { return (credited, rate) }
        }
        throw DomainValidationError.invalidValue("credited amount")
    }

    /// Category shares of the refund. They total the refund, use active expense categories and move no money. One
    /// uncategorized share stays without a classification, as a refund of an uncategorized purchase.
    private static func classifications(  // swiftlint:disable:this function_parameter_count
        _ parts: [NativeRecordSplitPart], amount: Money, component: ScopedReference<EventComponent>,
        metadata: RecordMetadata, purchase: LedgerEvent, book: LedgerBook
    ) throws -> [ClassificationSplit] {
        guard parts.allSatisfy({ $0.transfer == nil }),
            try parts.reduce(Money(.zero, currency: amount.currency), { try $0.adding($1.amount) }) == amount
        else { throw DomainValidationError.invalidValue("refund parts") }
        for category in parts.compactMap(\.category) {
            try category.require(spaceID: book.spaceID)
            // A category of the purchase stays usable after it is archived; another category must be active.
            let ofPurchase = purchase.content.classifications.contains { $0.category?.id == category.id }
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
