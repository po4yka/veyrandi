import CryptoKit
public import Foundation
import Security
public import VeyrandiCore

public enum NativePersonalAPIError: Error, Hashable, Sendable { case unknown, expired, revoked, scope, book }

public enum NativePersonalAPIScope: String, Codable, Hashable, Sendable, CaseIterable {
    case read, readAndAdd, readAndPropose, readAndEdit
}

public enum NativePersonalAPIRight: Hashable, Sendable { case read, add }

public enum NativePersonalAPILifetime: Hashable, Sendable {
    case days(Int)
    public var seconds: TimeInterval {
        switch self {
        case .days(let days): Double(days) * 86_400
        }
    }
}

public struct NativePersonalAPIGrant: Hashable, Sendable, Codable, Identifiable {
    public let id: UUID
    public let name: String
    public let scope: NativePersonalAPIScope
    public let createdAt: Date
    public let expiresAt: Date
    public var revokedAt: Date?
    public let book: UUID?
    let digest: String
}

public struct NativePersonalAPIIssued: Hashable, Sendable {
    public let grant: NativePersonalAPIGrant
    public let token: String
}

public protocol NativePersonalGrants: Sendable {
    var seal: NativeAutomationSeal? { get }
    func read() throws -> [NativePersonalAPIGrant]
    func change(
        replacingUnreadable: Bool, _ edit: ([NativePersonalAPIGrant]) -> [NativePersonalAPIGrant]
    ) throws
    func recordUse(_ id: UUID, at instant: Date) throws
    func lastUse(_ id: UUID) -> Date?
}

public struct NativePersonalAPIStore: Sendable {
    let storage: any NativePersonalGrants
    public var seal: NativeAutomationSeal? { storage.seal }

    public init(storage: any NativePersonalGrants) {
        self.storage = storage
    }

    public func grants() -> [NativePersonalAPIGrant] {
        do {
            return try readGrants()
        } catch {
            NativeFailureLog.record("personal API grants read", error)
            return []
        }
    }

    public func readGrants() throws -> [NativePersonalAPIGrant] {
        try storage.read().sorted { $0.createdAt > $1.createdAt }
    }

    public func grant(id: UUID) throws -> NativePersonalAPIGrant {
        guard let grant = try readGrants().first(where: { $0.id == id }) else { throw NativePersonalAPIError.unknown }
        return grant
    }

    public func issue(
        name: String, scope: NativePersonalAPIScope, lifetime: NativePersonalAPILifetime, book: UUID? = nil,
        at instant: Date
    ) throws -> NativePersonalAPIIssued {
        try issue(name: name, scope: scope, lifetime: lifetime, book: book, policy: (instant, false))
    }

    public func replaceUnreadable(
        name: String, scope: NativePersonalAPIScope, lifetime: NativePersonalAPILifetime, book: UUID? = nil,
        at instant: Date
    ) throws -> NativePersonalAPIIssued {
        try issue(name: name, scope: scope, lifetime: lifetime, book: book, policy: (instant, true))
    }

    private func issue(
        name: String, scope: NativePersonalAPIScope, lifetime: NativePersonalAPILifetime, book: UUID?,
        policy: (instant: Date, replacesUnreadable: Bool)
    ) throws -> NativePersonalAPIIssued {
        guard let label = DomainText.label(name, maximumLength: LedgerEventOrigin.agentLimit),
            label.utf8.count <= LedgerEventOrigin.agentBytes
        else {
            throw DomainValidationError.invalidValue("grant name")
        }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw NativePersonalAPIError.unknown
        }
        let token =
            "vyr_"
            + Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        let grant = NativePersonalAPIGrant(
            id: UUID(), name: label, scope: scope, createdAt: policy.instant,
            expiresAt: policy.instant.addingTimeInterval(lifetime.seconds), revokedAt: nil, book: book,
            digest: Self.digest(token))
        try storage.change(replacingUnreadable: policy.replacesUnreadable) { $0 + [grant] }
        return .init(grant: grant, token: token)
    }

    public func authorize(_ token: String, for right: NativePersonalAPIRight, at instant: Date) throws
        -> NativePersonalAPIGrant
    {
        let digest = Self.digest(token.trimmingCharacters(in: .whitespacesAndNewlines))
        guard let grant = grants().first(where: { $0.digest == digest }) else { throw NativePersonalAPIError.unknown }
        if grant.revokedAt != nil { throw NativePersonalAPIError.revoked }
        guard instant < grant.expiresAt else { throw NativePersonalAPIError.expired }
        if right == .add, grant.scope != .readAndAdd { throw NativePersonalAPIError.scope }
        return grant
    }

    public func revoke(_ id: UUID, at instant: Date) throws {
        try storage.change(replacingUnreadable: false) { grants in
            grants.map { grant in
                var value = grant
                if value.id == id, value.revokedAt == nil { value.revokedAt = instant }
                return value
            }
        }
    }

    public func recordUse(_ id: UUID, at instant: Date) throws {
        try storage.recordUse(id, at: instant)
    }

    public func lastUse(_ id: UUID) -> Date? {
        storage.lastUse(id)
    }

    private static func digest(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
    }

}

public struct NativePersonalAPIRecord: Hashable, Sendable, Codable {
    public let id: String
    public let date: String
    public let kind: String
    public let amount: String
    public let currency: String
    public let account: String
    public let category: String?
    public let note: String?
    public init(
        id: String, date: String, kind: String, amount: String, currency: String, account: String, category: String?,
        note: String?
    ) {
        self.id = id; self.date = date; self.kind = kind; self.amount = amount; self.currency = currency
        self.account = account; self.category = category; self.note = note
    }
}

public enum NativePersonalAPIRecords {
    public static func rows(
        in book: LedgerBook, from: FinancialDate, through: FinancialDate
    ) -> [NativePersonalAPIRecord] {
        let units = Dictionary(book.units.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let accounts = Dictionary(book.accounts.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let categories = Dictionary(
            book.catalog.categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return book.events
            .filter { event in
                event.metadata.state.isActive && event.dates.financialDate >= from
                    && event.dates.financialDate <= through
            }
            .sorted { $0.dates.financialDate < $1.dates.financialDate }
            .flatMap { event in
                event.movements.map { movement in
                    let component = event.components.first { $0.id == movement.component.id }
                    let account = units[movement.accountUnit.id].flatMap { accounts[$0.account.id] } ?? ""
                    let names = event.content.classifications.filter { $0.component.id == movement.component.id }
                        .compactMap { $0.category.flatMap { categories[$0.id] } }
                    return NativePersonalAPIRecord(
                        id: movement.id.rawValue.uuidString, date: dateText(event.dates.financialDate),
                        kind: component.map { "\($0.purpose)" } ?? "", amount: movement.amount.amount.canonicalString,
                        currency: movement.amount.currency.code, account: account,
                        category: names.isEmpty ? nil : names.joined(separator: "; "),
                        note: event.content.note)
                }
            }
    }

    public static func json(_ rows: [NativePersonalAPIRecord]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(rows)
    }

    public static func dateText(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
    }
}
