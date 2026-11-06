import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Reads the catalog that the host app wrote. A missing file gives no entity, so a saved reference fails instead of
/// resolving to another item with the same name.
enum FinanceEntityCatalog {
    static func items(_ kind: NativeAutomationCatalog.Kind, spaceID: UUID? = nil) -> [NativeAutomationCatalog.Item] {
        guard let catalog = NativeAutomationCatalogStore.read(), spaceID == nil || spaceID == catalog.spaceID
        else { return [] }
        return catalog.items.filter { $0.kind == kind }
    }
}

/// The book that an action writes to or reads from. The person selects it; an action never takes the open book.
struct FinanceBookEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Book", table: "AppIntents"))
    static let defaultQuery = FinanceBookQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct FinanceBookQuery: EntityQuery {
    private func books() -> [FinanceBookEntity] {
        NativeAutomationCatalogStore.read().map { [.init(id: $0.spaceID, name: $0.spaceName)] } ?? []
    }

    func entities(for identifiers: [UUID]) async throws -> [FinanceBookEntity] {
        books().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [FinanceBookEntity] { books() }
}

/// One currency balance of an account. The identifier is stable and a rename does not change it.
struct FinanceAccountEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Account", table: "AppIntents"))
    static let defaultQuery = FinanceAccountQuery()

    let id: UUID
    let name: String
    let currency: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(currency)")
    }

    init?(_ item: NativeAutomationCatalog.Item) {
        guard let id = UUID(uuidString: item.id), let currency = item.currency else { return nil }
        self.id = id
        name = item.name
        self.currency = currency
    }
}

struct FinanceAccountQuery: EntityStringQuery {
    private func accounts() -> [FinanceAccountEntity] {
        FinanceEntityCatalog.items(.account).compactMap(FinanceAccountEntity.init)
    }

    func entities(for identifiers: [UUID]) async throws -> [FinanceAccountEntity] {
        accounts().filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [FinanceAccountEntity] {
        accounts().filter { $0.name.localizedCaseInsensitiveContains(string) }
    }

    func suggestedEntities() async throws -> [FinanceAccountEntity] { accounts() }
}

struct FinanceCategoryEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Category", table: "AppIntents"))
    static let defaultQuery = FinanceCategoryQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init?(_ item: NativeAutomationCatalog.Item) {
        guard let id = UUID(uuidString: item.id) else { return nil }
        self.id = id
        name = item.name
    }
}

struct FinanceCategoryQuery: EntityStringQuery {
    private func categories() -> [FinanceCategoryEntity] {
        FinanceEntityCatalog.items(.category).compactMap(FinanceCategoryEntity.init)
    }

    func entities(for identifiers: [UUID]) async throws -> [FinanceCategoryEntity] {
        categories().filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [FinanceCategoryEntity] {
        categories().filter { $0.name.localizedCaseInsensitiveContains(string) }
    }

    func suggestedEntities() async throws -> [FinanceCategoryEntity] { categories() }
}

/// An amount with the minor units of its currency, so the format never rounds it.
enum FinanceAmountText {
    static func exact(_ money: Money) -> String {
        money.amount.decimalValue.formatted(
            .currency(code: money.currency.code).precision(.fractionLength(money.currency.minorUnits)))
    }
}

/// A result of the Find action. The amount is nil while amounts are hidden.
struct FinanceItemEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Finance item", table: "AppIntents"))
    static let defaultQuery = FinanceItemQuery()

    let id: String
    @Property(title: LocalizedStringResource("Name", table: "AppIntents"))
    var name: String
    @Property(title: LocalizedStringResource("Date", table: "AppIntents"))
    var date: Date?
    @Property(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount?

    private let amountText: String?

    var displayRepresentation: DisplayRepresentation {
        guard let amountText else { return DisplayRepresentation(title: "\(name)") }
        return DisplayRepresentation(title: "\(name)", subtitle: "\(amountText)")
    }

    init(_ item: NativeAutomationCatalog.Item, timeZone: TimeZone) {
        id = item.id
        amountText = item.amount.map { ($0.isEstimated ? "≈ " : "") + FinanceAmountText.exact($0.money) }
        name = item.name.isEmpty ? String(localized: "Record", table: "AppIntents") : item.name
        date = item.date.flatMap { day in
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }
        amount = item.amount.map {
            IntentCurrencyAmount(amount: $0.money.amount.decimalValue, currencyCode: $0.money.currency.code)
        }
    }
}

struct FinanceItemQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [FinanceItemEntity] {
        (NativeAutomationCatalogStore.read()?.items ?? [])
            .filter { identifiers.contains($0.id) }
            .map { FinanceItemEntity($0, timeZone: .current) }
    }
}

enum FinanceItemKind: String, AppEnum {
    case record, account, category, budget, goal, service, due

    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Finance item type", table: "AppIntents"))
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .record: DisplayRepresentation(title: LocalizedStringResource("Records", table: "AppIntents")),
        .account: DisplayRepresentation(title: LocalizedStringResource("Accounts", table: "AppIntents")),
        .category: DisplayRepresentation(title: LocalizedStringResource("Categories", table: "AppIntents")),
        .budget: DisplayRepresentation(title: LocalizedStringResource("Budgets", table: "AppIntents")),
        .goal: DisplayRepresentation(title: LocalizedStringResource("Goals", table: "AppIntents")),
        .service: DisplayRepresentation(title: LocalizedStringResource("Services", table: "AppIntents")),
        .due: DisplayRepresentation(title: LocalizedStringResource("Due", table: "AppIntents")),
    ]

    var catalogKind: NativeAutomationCatalog.Kind {
        switch self {
        case .record: .record
        case .account: .account
        case .category: .category
        case .budget: .budget
        case .goal: .goal
        case .service: .service
        case .due: .due
        }
    }
}
