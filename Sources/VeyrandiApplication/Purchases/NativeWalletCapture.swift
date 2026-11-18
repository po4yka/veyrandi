public import Foundation
public import VeyrandiCore

public enum NativeWalletCaptureState: Hashable, Sendable {
    /// Not confirmed: it is in no total until a person confirms it as an expense.
    case pending
    case confirmed(EntityID<LedgerEvent>)
    case rejected
}

/// A payment that a Wallet transaction automation reported (F-019, F-268). It is a draft: a declined payment, a
/// timeout, or a repeat never changes a total.
public struct NativeWalletCapture: Hashable, Sendable, Identifiable {
    /// The event identity. A repeated trigger for the same payment has the same identity.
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

    /// The same amount, merchant, and card within one minute is one payment.
    public static func identity(amount: Money, merchant: String, card: String, at instant: Date) -> String {
        let minute = Int((instant.timeIntervalSince1970 / 60).rounded(.down))
        let parts: [String] = [
            amount.currency.code, amount.amount.canonicalString, merchant.lowercased(), card.lowercased(),
            String(minute),
        ]
        return parts.joined(separator: "|")
    }

    /// The same amount, merchant, and card less than a minute apart is one payment, also across a minute boundary,
    /// such as 12:00:59 and 12:01:01.
    public func isRepeat(of other: Self) -> Bool {
        amount == other.amount && merchant.lowercased() == other.merchant.lowercased()
            && card.lowercased() == other.card.lowercased()
            && abs(capturedAt.timeIntervalSince(other.capturedAt)) < 60
    }

    /// The local day of the payment.
    public var day: FinancialDate? { try? DomainTimeZone.day(of: capturedAt, in: timeZoneIdentifier) }
}

/// One payment that the intent saw before the app opened the book. The app moves it into the purchase book.
public struct NativeWalletInboxEntry: Codable, Hashable, Sendable {
    public let amount: String
    public let currency: String
    public let merchant: String
    public let card: String
    public let capturedAt: Date
    public let timeZoneIdentifier: String
    /// The space of the book that was open last when the payment arrived; nil when no book was open yet.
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

/// The file the intent appends to. Reads and writes are atomic. A file whose content is not an inbox is replaced by
/// the new entry. A file that cannot be read now still holds payments, so the append fails and the file stays.
public struct NativeWalletInbox: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public func append(_ entry: NativeWalletInboxEntry) throws {
        var entries: [NativeWalletInboxEntry]
        do { entries = try read() } catch is DecodingError { entries = [] }
        // A repeated trigger is the same payment even with another capture time.
        let capture = try? entry.capture()
        let repeated = entries.contains { known in
            guard let capture, let other = try? known.capture() else { return false }
            return capture.isRepeat(of: other)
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

    /// Keeps only the given entries: the ones that belong to a book that is not open now.
    public func keep(_ entries: [NativeWalletInboxEntry]) throws {
        guard !entries.isEmpty else { return try clear() }
        try JSONEncoder().encode(entries).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// The entries for the open space: tagged with it, or untagged because no book was open when they arrived.
    public static func belongs(_ entry: NativeWalletInboxEntry, to spaceID: UUID) -> Bool {
        entry.spaceID == nil || entry.spaceID == spaceID
    }

    /// Adds the inbox payments to the book once each; a repeat of a known payment is dropped.
    public static func merge(_ entries: [NativeWalletInboxEntry], into book: inout NativePurchaseBook) -> Int {
        var added = 0
        for entry in entries {
            guard let capture = try? entry.capture(),
                !book.captures.contains(where: { $0.id == capture.id || capture.isRepeat(of: $0) })
            else { continue }
            book.captures.append(capture)
            added += 1
        }
        return added
    }
}

/// The budget line of a Wallet tap reply (F-268): what the main budget would have left after the payment. It needs
/// an exact remaining amount in the currency of the payment; otherwise the reply names no budget.
public enum NativeWalletReply {
    public static func left(after payment: Money, in budget: SystemSurfaceBudget) throws -> Money? {
        guard let remaining = budget.remaining, !remaining.isEstimated,
            remaining.money.currency == payment.currency
        else { return nil }
        return try remaining.money.subtracting(payment)
    }

    /// The allowance preview of the reply: what the budget would have left after the payment, over the days left in
    /// its period, today included, rounded once. A payment over the budget gives zero a day. Nil when the reply names
    /// no budget, or when the period has no day left.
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
