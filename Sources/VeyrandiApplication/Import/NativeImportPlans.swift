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
    private static let words: [AccountType: [String]] = [
        .bank: [
            "checking", "current", "debit", "bank account", "текущий", "дебетовая", "банк", "girokonto", "bankkonto",
            "cuenta corriente", "debito", "banco", "compte courant", "banque", "conto corrente", "corrente", "banca",
            "conta corrente", "поточний", "дебетова", "банківський рахунок", "rachunek bieżący",
            "rachunek rozliczeniowy", "konto osobiste", "betaalrekening", "zichtrekening",
            "은행", "입출금", "입출금통장", "보통예금", "체크", "储蓄卡", "借记卡", "银行卡",
            "銀行", "活期存款", "支票帳戶", "普通", "普通預金", "当座",
            "جاري", "حساب جاري", "بنك", "مصرف", "עובר ושב", "עו״ש", "עו\"ש", "בנק", "חשבון בנק", "rekening",
            "rekening giro", "giro", "tabungan", "ธนาคาร",
            "บัญชีธนาคาร", "กระแสรายวัน",
            "บัตรเดบิต",
        ],
        .cash: [
            "wallet", "наличные", "готівка", "гаманець", "bargeld", "brieftasche",
            "efectivo", "especes", "portefeuille", "contanti", "portafoglio", "carteira", "dinheiro",
            "gotówka", "portfel", "contant", "contant geld", "portemonnee", "cash", "현금", "지갑", "现金", "钱包", "現金",
            "錢包", "財布",
            "نقد", "نقدي", "محفظة", "מזומן", "ארנק", "tunai", "kas", "dompet", "เงินสด", "กระเป๋าเงิน",
        ],
        .savings: [
            "saving", "savings account", "сберегательный", "накопительный", "sparkonto", "tagesgeld",
            "ощадний", "накопичувальний", "ощадний рахунок",
            "ahorro", "ahorros", "cuenta de ahorro", "epargne", "livret", "risparmio", "conto di risparmio",
            "poupanca", "konto oszczędnościowe", "oszczędności", "spaarrekening", "spaargeld",
            "저축", "적금", "储蓄账户", "儲蓄", "儲蓄帳戶", "貯蓄", "貯蓄預金",
            "ادخار", "توفير", "حساب توفير", "حساب ادخار", "חיסכון", "חשבון חיסכון", "ออมทรัพย์", "บัญชีออมทรัพย์",
        ],
        .deposit: [
            "term deposit", "вклад", "депозит", "строковий депозит", "festgeld",
            "deposito", "plazo fijo", "depot a terme", "compte a terme", "conto deposito", "cdb", "deposito a prazo",
            "lokata", "lokata terminowa", "termijnrekening", "termijndeposito",
            "예금", "정기예금", "定期存款", "定存", "定期預金", "定期",
            "وديعة", "وديعة لأجل", "פיקדון", "פק״מ", "פק\"מ", "ฝากประจำ", "บัญชีเงินฝากประจำ",
        ],
        .credit: [
            "card", "credit card", "ccard", "creditline", "credit line", "кредитная карта", "кредит", "kreditkarte",
            "kredit", "кредитна картка", "картка",
            "tarjeta de credito", "credito", "tarjeta", "carte", "carte de credit", "carta di credito", "cartao",
            "cartao de credito",
            "karta kredytowa", "karta", "kredyt", "creditcard", "kredietkaart",
            "신용카드", "대출", "信用卡", "クレジットカード", "カード",
            "بطاقة", "بطاقة ائتمان", "بطاقة ائتمانية", "ائتمان", "قرض", "כרטיס", "כרטיס אשראי", "אשראי", "הלוואה",
            "kartu kredit", "paylater", "บัตรเครดิต",
            "สินเชื่อ",
        ],
        .investment: [
            "brokerage", "invst", "инвестиционный", "брокерский",
            "інвестиційний", "брокерський", "depot", "wertpapierdepot",
            "inversion", "inversiones", "compte-titres", "compte titres", "investimento", "titoli", "investimentos",
            "corretora", "rachunek maklerski", "inwestycje", "beleggingsrekening", "effectenrekening",
            "투자", "증권", "投资账户", "证券账户", "證券", "投資", "証券",
            "استثمار", "محفظة استثمارية", "أسهم", "השקעות", "תיק השקעות", "ניירות ערך", "investasi", "reksa dana",
            "saham", "การลงทุน", "กองทุน", "หุ้น",
        ],
    ]

    static func type(_ word: String) -> AccountType? {
        let key = NativeImportValues.key(word).trimmingCharacters(in: .whitespaces)
        if let exact = AccountType(rawValue: key) { return exact }
        return words.first { type, names in
            let nordic = [finnishWords, swedishWords, norwegianWords, danishWords]
            let added = ([hindiWords] + nordic).flatMap { $0[type, default: []] }
            return (names + added).contains { NativeImportValues.key($0) == key }
        }?.key
    }
}
