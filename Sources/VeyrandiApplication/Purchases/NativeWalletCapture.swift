public import Foundation
public import VeyrandiCore

public enum NativeWalletCaptureState: Hashable, Sendable {
    case pending
    case confirmed(EntityID<LedgerEvent>)
    case rejected
}

public struct NativeWalletCapture: Hashable, Sendable, Identifiable {
    public let id: String
    public let amount: Money
    public let merchant: String
    public let card: String
    public let capturedAt: Date
    public let timeZoneIdentifier: String
    public var state: NativeWalletCaptureState

    public init(
        amount: Money, merchant: String, card: String, capturedAt: Date, timeZoneIdentifier: String,
        state: NativeWalletCaptureState = .pending, id: String? = nil
    ) throws {
        guard DomainText.label(merchant, maximumLength: 120) != nil, card.count <= 120,
            capturedAt.timeIntervalSinceReferenceDate.isFinite
        else { throw DomainValidationError.invalidValue("wallet capture") }
        try amount.requirePositive()
        self.amount = amount
        self.merchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        self.card = card.trimmingCharacters(in: .whitespacesAndNewlines)
        self.capturedAt = capturedAt
        self.timeZoneIdentifier = timeZoneIdentifier
        self.state = state
        self.id = id ?? Self.identity(amount: amount, merchant: self.merchant, card: self.card, at: capturedAt)
    }

    public static func identity(amount: Money, merchant: String, card: String, at instant: Date) -> String {
        let minute = Int((instant.timeIntervalSince1970 / 60).rounded(.down))
        let parts: [String] = [
            amount.currency.code, amount.amount.canonicalString, merchant.lowercased(), card.lowercased(),
            String(minute),
        ]
        return parts.joined(separator: "|")
    }

    public func isRepeat(of other: Self) -> Bool {
        amount == other.amount && merchant.lowercased() == other.merchant.lowercased()
            && card.lowercased() == other.card.lowercased()
            && abs(capturedAt.timeIntervalSince(other.capturedAt)) < 60
    }

    public var day: FinancialDate? {
        do {
            return try DomainTimeZone.day(of: capturedAt, in: timeZoneIdentifier)
        } catch {
            NativeFailureLog.record("wallet capture day", error)
            return nil
        }
    }
}

public struct NativeWalletInboxEntry: Codable, Hashable, Sendable {
    public let amount: String
    public let currency: String
    public let merchant: String
    public let card: String
    public let capturedAt: Date
    public let timeZoneIdentifier: String
    public let spaceID: UUID?

    public init(
        amount: String, currency: String, merchant: String, card: String, capturedAt: Date, timeZoneIdentifier: String,
        spaceID: UUID? = nil
    ) {
        self.amount = amount
        self.currency = currency
        self.merchant = merchant
        self.card = card
        self.capturedAt = capturedAt
        self.timeZoneIdentifier = timeZoneIdentifier
        self.spaceID = spaceID
    }

    public func capture() throws -> NativeWalletCapture {
        try .init(
            amount: Money(amount, currency: Currency(code: currency)), merchant: merchant, card: card,
            capturedAt: capturedAt, timeZoneIdentifier: timeZoneIdentifier)
    }
}

public struct NativeWalletInbox: Sendable {
    private let files: NativeCaptureEntryFiles<NativeWalletInboxEntry>

    public init(directory: URL, now: @escaping @Sendable () -> Date) {
        files = .init(directory: directory, stage: "wallet inbox read", now: now)
    }

    public func append(_ entry: NativeWalletInboxEntry) throws { try files.append(entry) }

    public func read() throws -> [NativeWalletInboxEntry] {
        var kept: [NativeWalletInboxEntry] = []
        for held in try files.stored() where !kept.contains(where: { Self.isRepeat(held.entry, of: $0) }) {
            kept.append(held.entry)
        }
        return kept
    }

    public func remove(_ entries: [NativeWalletInboxEntry]) throws {
        for held in try files.stored()
        where entries.contains(where: { $0 == held.entry || Self.isRepeat(held.entry, of: $0) }) {
            try FileManager.default.removeItem(at: held.url)
        }
    }

    private static func isRepeat(_ entry: NativeWalletInboxEntry, of known: NativeWalletInboxEntry) -> Bool {
        guard entry.spaceID == known.spaceID else { return false }
        do {
            return try entry.capture().isRepeat(of: known.capture())
        } catch {
            return false
        }
    }

    public static func belongs(_ entry: NativeWalletInboxEntry, to spaceID: UUID) -> Bool {
        entry.spaceID == nil || entry.spaceID == spaceID
    }

    public static func merge(_ entries: [NativeWalletInboxEntry], into book: inout NativePurchaseBook) -> Int {
        var added = 0
        for entry in entries {
            let capture: NativeWalletCapture
            do {
                capture = try entry.capture()
            } catch {
                NativeFailureLog.record("wallet inbox merge", error)
                continue
            }
            guard !book.captures.contains(where: { $0.id == capture.id || capture.isRepeat(of: $0) }) else { continue }
            book.captures.append(capture)
            added += 1
        }
        return added
    }
}

public enum NativeWalletReply {
    public static func left(after payment: Money, in budget: SystemSurfaceBudget) throws -> Money? {
        guard let remaining = budget.remaining, !remaining.isEstimated,
            remaining.money.currency == payment.currency
        else { return nil }
        return try remaining.money.subtracting(payment)
    }

    public static func allowance(
        after payment: Money, in budget: SystemSurfaceBudget, today: FinancialDate
    ) throws -> Money? {
        guard let left = try left(after: payment, in: budget),
            let allowance = try DailyAllowance.evaluate(
                capacity: MoneyCalculations.quantity(left), today: today, period: budget.period
            ).allowance
        else { return nil }
        return try MoneyCalculations.quantize(allowance, using: DecimalQuantization(scale: left.currency.minorUnits))
            .money
    }
}
