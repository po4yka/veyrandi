import CryptoKit
import Foundation
public import VeyrandiCore

/// An Account value that matches no open account. Nothing exists until the import commits.
public struct NativeImportAccountPlan: Hashable, Sendable, Identifiable {
    public let key: String
    public let sourceName: String
    public let name: String
    public let type: AccountType
    /// False when the Account type word of the file named no type; the plan then uses Bank.
    public let typeRecognized: Bool
    public let choice: NativeImportAccountChoice
    /// The most common currency among the rows of the account.
    public let currency: Currency?
    /// The day before the earliest row: the date of the zero opening balance.
    public let openingDate: FinancialDate?
    public let rowCount: Int
    /// False when the name is empty, longer than 40 characters, or equal to another open or planned account.
    public let nameIsValid: Bool
    public var id: String { key }
}

public struct NativeImportAmbiguousAccount: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let candidates: Set<EntityID<Account>>
}

/// A category that the import creates, with the group (a parent category) that it goes under.
public struct NativeImportCategoryPlan: Hashable, Sendable, Identifiable {
    public let key: String
    public let name: String
    public let group: String?
    /// The existing group, or nil when the group is new or there is no group.
    public let existingGroup: ScopedReference<VeyrandiCore.Category>?
    public let applicability: CategoryApplicability
    /// Other groups under which ready rows name this category. A category name is unique in a book, so
    /// `Car:Insurance` and `Home:Insurance` make one category under `group`; the map step says so.
    public let otherGroups: [String]
    public var id: String { key }
}

/// The evaluated file: every row with its state, and the accounts, groups, and categories that a commit creates.
public struct NativeImportPreview: Hashable, Sendable {
    /// The import of this file that a commit writes. Each Undo import starts a new generation.
    public let generation: Int
    public let rows: [NativeImportRow]
    public let accounts: [NativeImportAccountPlan]
    public let ambiguousAccounts: [NativeImportAmbiguousAccount]
    public let categories: [NativeImportCategoryPlan]
    /// Names of groups that do not exist yet.
    public let newGroups: [String]
    /// Existing categories that a row named under another group. Groups apply to new categories only.
    public let keptCategories: [String]
    /// The Repeat proposals of the ready expense rows, in row order.
    public let repeats: [NativeImportRepeatPlan]

    public var readyRows: [NativeImportRow] { rows.filter { $0.state == .ready } }
    public var failedCount: Int { rows.filter { if case .failed = $0.state { true } else { false } }.count }
    public var duplicateCount: Int { rows.filter { $0.state == .duplicate }.count }
    public var skippedCount: Int { rows.filter { $0.state == .skipped }.count }

    /// The planned accounts that ready rows use. A plan with an unusable name blocks the commit.
    public var createdAccounts: [NativeImportAccountPlan] {
        let used = Set(readyRows.compactMap { if case .planned(let key) = $0.account { key } else { nil } })
        return accounts.filter { $0.choice == .create && used.contains($0.key) }
    }

    public var createdCategories: [NativeImportCategoryPlan] {
        let used = Set(readyRows.compactMap { if case .planned(let key) = $0.category { key } else { nil } })
        return categories.filter { used.contains($0.key) }
    }

    public var createdGroups: [String] {
        let used = Set(
            createdCategories.compactMap { $0.existingGroup == nil ? $0.group.map(NativeImportValues.key) : nil })
        return newGroups.filter { used.contains(NativeImportValues.key($0)) }
    }

    /// The ticked proposals: the repeating payments that a commit creates.
    public var createdRepeats: [NativeImportRepeatPlan] { repeats.filter(\.isOn) }

    public var canCommit: Bool { !readyRows.isEmpty && createdAccounts.allSatisfy(\.nameIsValid) }
}

/// Stable identities derived from the space, the file digest, and a role. A retry of the same file gives the same
/// records, so a second import of a file finds its rows as already imported.
enum NativeImportIdentity {
    static func uuid(_ parts: [String]) -> UUID {
        let digest = Array(SHA256.hash(data: Data(parts.joined(separator: "\u{1F}").utf8)))
        var bytes = Array(digest.prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(
            uuid: (
                bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7], bytes[8], bytes[9],
                bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
            ))
    }

    static func bankRow(digest: String, row: String) -> UUID { uuid([digest, "bank-row", row]) }

    static func event(space: SpaceID, digest: String, row: String, generation: Int) -> EntityID<LedgerEvent> {
        .init(uuid([space.rawValue.uuidString, digest, "event", row, String(generation)]))
    }
}

/// Account type words of bank files and of an Account type column, in English and Russian.
enum NativeImportAccountTypes {
    static func type(_ word: String) -> AccountType? {
        let key = NativeImportValues.key(word).trimmingCharacters(in: .whitespaces)
        if let exact = AccountType(rawValue: key) { return exact }
        let words: [AccountType: [String]] = [
            .bank: ["checking", "current", "debit", "bank account", "текущий", "дебетовая", "банк"],
            .cash: ["wallet", "наличные"],
            .savings: ["saving", "savings account", "сберегательный", "накопительный"],
            .deposit: ["term deposit", "вклад", "депозит"],
            .credit: ["card", "credit card", "ccard", "creditline", "credit line", "кредитная карта", "кредит"],
            .investment: ["brokerage", "invst", "инвестиционный", "брокерский"],
        ]
        return words.first { $0.value.contains(key) }?.key
    }
}
