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
    public let url: URL

    public init(url: URL) { self.url = url }

    public func append(_ entry: NativeWalletInboxEntry) throws {
        var entries: [NativeWalletInboxEntry]
        do { entries = try read() } catch is DecodingError { entries = [] }
        var capture: NativeWalletCapture?
        do {
            capture = try entry.capture()
        } catch {
            NativeFailureLog.record("wallet inbox new entry", error)
        }
        let repeated = entries.contains { known in
            guard known.spaceID == entry.spaceID, let capture else { return false }
            do {
                return try capture.isRepeat(of: known.capture())
            } catch {
                return false
            }
        }
        guard !repeated else { return }
        entries.append(entry)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        try JSONEncoder().encode(entries).write(to: url, options: options)
    }

    public func read() throws -> [NativeWalletInboxEntry] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try JSONDecoder().decode([NativeWalletInboxEntry].self, from: Data(contentsOf: url))
    }

    public func clear() throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    public func keep(_ entries: [NativeWalletInboxEntry]) throws {
        guard !entries.isEmpty else { return try clear() }
        try JSONEncoder().encode(entries).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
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
