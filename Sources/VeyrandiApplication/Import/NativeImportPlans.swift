import CryptoKit
import Foundation
public import VeyrandiCore

public struct NativeImportAccountPlan: Hashable, Sendable, Identifiable {
    public let key: String
    public let sourceName: String
    public let name: String
    public let type: AccountType
    public let typeRecognized: Bool
    public let choice: NativeImportAccountChoice
    public let currency: Currency?
    public let openingDate: FinancialDate?
    public let rowCount: Int
    public let nameIsValid: Bool
    public var id: String { key }
}

public struct NativeImportAmbiguousAccount: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let candidates: Set<EntityID<Account>>
}

public struct NativeImportCategoryPlan: Hashable, Sendable, Identifiable {
    public let key: String
    public let name: String
    public let group: String?
    public let existingGroup: ScopedReference<VeyrandiCore.Category>?
    public let applicability: CategoryApplicability
    public let otherGroups: [String]
    public var id: String { key }
}

public struct NativeImportPreview: Hashable, Sendable {
    public let generation: Int
    public let rows: [NativeImportRow]
    public let accounts: [NativeImportAccountPlan]
    public let ambiguousAccounts: [NativeImportAmbiguousAccount]
    public let categories: [NativeImportCategoryPlan]
    public let newGroups: [String]
    public let keptCategories: [String]
    public let repeats: [NativeImportRepeatPlan]

    public var readyRows: [NativeImportRow] { rows.filter { $0.state == .ready } }
    public var failedCount: Int { rows.filter { if case .failed = $0.state { true } else { false } }.count }
    public var duplicateCount: Int { rows.filter { $0.state == .duplicate }.count }
    public var skippedCount: Int { rows.filter { $0.state == .skipped }.count }

    public var createdAccounts: [NativeImportAccountPlan] {
        let used = Set(
            readyRows.flatMap { row in
                [row.account, row.transfer.flatMap { if case .account(let ref) = $0 { ref } else { nil } }]
            }.compactMap { if case .planned(let key) = $0 { key } else { nil } })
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

    public var createdRepeats: [NativeImportRepeatPlan] { repeats.filter(\.isOn) }

    public var canCommit: Bool { !readyRows.isEmpty && createdAccounts.allSatisfy(\.nameIsValid) }
}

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

    static func rowKey(_ file: NativeImportFile, row: String, account: NativeImportAccountRef?) -> String {
        guard let transaction = file.table.transactionIDs[row], let account else { return row }
        switch account {
        case .existing(let unit):
            return uuid(["ofx", unit.metadata.spaceID.rawValue.uuidString, unit.id.rawValue.uuidString, transaction])
                .uuidString
        case .planned(let key):
            return uuid(["ofx-plan", key, transaction]).uuidString
        }
    }

    static func bankRow(_ file: NativeImportFile, row: String, key: String) -> UUID {
        if file.table.transactionIDs[row] != nil { return uuid(["bank-row", key]) }
        return file.lines[key]?.bankImportRow ?? uuid([file.digest, "bank-row", key])
    }

    static func event(space: SpaceID, file: NativeImportFile, row: String, generation: Int) -> EntityID<LedgerEvent> {
        guard let line = file.lines[row] else {
            return .init(uuid([space.rawValue.uuidString, file.digest, "event", row, String(generation)]))
        }
        return .init(uuid([space.rawValue.uuidString, line.source.id.uuidString, "event", row]))
    }
}

enum NativeImportAccountTypes {
    static func type(_ word: String) -> AccountType? {
        let key = NativeImportValues.key(word).trimmingCharacters(in: .whitespaces)
        if let exact = AccountType(rawValue: key) { return exact }
        let words: [AccountType: [String]] = [
            .bank: [
                "checking", "current", "debit", "bank account", "текущий", "дебетовая", "банк",
                "cuenta corriente", "debito", "banco",
            ],
            .cash: ["wallet", "наличные", "efectivo"],
            .savings: [
                "saving", "savings account", "сберегательный", "накопительный",
                "ahorro", "ahorros", "cuenta de ahorro",
            ],
            .deposit: ["term deposit", "вклад", "депозит", "deposito", "plazo fijo"],
            .credit: [
                "card", "credit card", "ccard", "creditline", "credit line", "кредитная карта", "кредит",
                "tarjeta de credito", "credito", "tarjeta",
            ],
            .investment: ["brokerage", "invst", "инвестиционный", "брокерский", "inversion", "inversiones"],
        ]
        return words.first { $0.value.contains(key) }?.key
    }
}
