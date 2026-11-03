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

    public init(
        amount: String, currency: String, merchant: String, card: String, capturedAt: Date, timeZoneIdentifier: String
    ) {
        self.amount = amount
        self.currency = currency
        self.merchant = merchant
        self.card = card
        self.capturedAt = capturedAt
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    public func capture() throws -> NativeWalletCapture {
        try .init(
            amount: Money(amount, currency: Currency(code: currency)), merchant: merchant, card: card,
            capturedAt: capturedAt, timeZoneIdentifier: timeZoneIdentifier)
    }
}

/// The file the intent appends to. Reads and writes are atomic; an unreadable file is replaced by the new entry.
public struct NativeWalletInbox: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public func append(_ entry: NativeWalletInboxEntry) throws {
        var entries = (try? read()) ?? []
        guard !entries.contains(entry) else { return }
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

    /// Adds the inbox payments to the book once each; a repeat of a known payment is dropped.
    public static func merge(_ entries: [NativeWalletInboxEntry], into book: inout NativePurchaseBook) -> Int {
        var added = 0
        for entry in entries {
            guard let capture = try? entry.capture(), !book.captures.contains(where: { $0.id == capture.id })
            else { continue }
            book.captures.append(capture)
            added += 1
        }
        return added
    }
}
