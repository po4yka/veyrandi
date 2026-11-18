import AppIntents
import Foundation
// swiftlint:disable:next unused_import
import SwiftUI  // result(dialog:view:); the analyzer does not see this member import.
import VeyrandiApplication
import VeyrandiCore

/// An expense category of the current month in the snapshot. The identifier is the category UUID, or
/// "uncategorized" for records without a category.
struct CategorySpendingEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Category", table: "AppIntents"))
    static let defaultQuery = CategorySpendingQuery()
    static let uncategorized = "uncategorized"

    let id: String
    let name: String?

    var displayRepresentation: DisplayRepresentation {
        guard let name else {
            return DisplayRepresentation(title: LocalizedStringResource("Uncategorized", table: "AppIntents"))
        }
        return DisplayRepresentation(title: "\(name)")
    }

    init(_ category: SystemSurfaceCashFlow.Category) {
        id = category.categoryID?.uuidString ?? Self.uncategorized
        name = category.name
    }

    init(_ item: NativeAutomationCatalog.Item) {
        id = item.id
        name = item.name
    }

    func matches(_ category: SystemSurfaceCashFlow.Category) -> Bool {
        id == (category.categoryID?.uuidString ?? Self.uncategorized)
    }
}

/// Offers only the categories of an open snapshot. A locked or unavailable snapshot offers none. While amounts
/// are hidden it offers every category of the book, so the choices do not show which ones have spending.
struct CategorySpendingQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [CategorySpendingEntity] {
        Self.categories().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [CategorySpendingEntity] {
        Self.categories()
    }

    private static func categories() -> [CategorySpendingEntity] {
        guard case .open(let content, let snapshot) = SystemSurfaceIntentAnswer.gate(SystemSurfaceSnapshotReader.read())
        else { return [] }
        if snapshot.amountsHidden { return FinanceEntityCatalog.items(.category).map(CategorySpendingEntity.init) }
        return (content.cashFlow?.categories ?? []).map(CategorySpendingEntity.init)
    }
}

/// "How much did I spend on groceries this month?": the recorded expense of one category this month.
struct CategorySpendingIntent: AppIntent {
    static let title = LocalizedStringResource("Category spending", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Tells how much you spent on a category this month.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Category", table: "AppIntents"))
    var category: CategorySpendingEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let categoryID = category.id == CategorySpendingEntity.uncategorized ? nil : UUID(uuidString: category.id)
        let name = category.name ?? String(localized: LocalizedStringResource("Uncategorized", table: "AppIntents"))
        let kind = SystemSurfaceSnippetView.Kind.categorySpending(categoryID: categoryID, name: name)
        let snapshot = SystemSurfaceIntentAnswer.current(SystemSurfaceSnapshotReader.read(), for: kind)
        return .result(
            dialog: dialog(snapshot),
            view: SystemSurfaceSnippetView(snapshot: snapshot, kind: kind))
    }

    private func dialog(_ stored: SystemSurfaceSnapshot?) -> IntentDialog {
        let content: SystemSurfaceContent, snapshot: SystemSurfaceSnapshot
        switch SystemSurfaceIntentAnswer.gate(stored) {
        case .closed(let dialog): return dialog
        case .open(let value, let read): (content, snapshot) = (value, read)
        }
        if snapshot.amountsHidden { return SystemSurfaceIntentAnswer.hidden }
        let name = category.name ?? String(localized: LocalizedStringResource("Uncategorized", table: "AppIntents"))
        guard let row = content.cashFlow?.categories.first(where: category.matches) else {
            return IntentDialog(
                LocalizedStringResource("You spent nothing on \(name) this month.", table: "AppIntents"))
        }
        guard let amount = row.amount else { return SystemSurfaceIntentAnswer.incomplete }
        if amount.money.isNegative, let excess = try? amount.money.negated() {
            let value = SystemSurfaceIntentAnswer.money(.init(excess, isEstimated: amount.isEstimated), in: snapshot)
            return IntentDialog(
                LocalizedStringResource(
                    "Refunds exceeded spending on \(name) this month by \(value).", table: "AppIntents"))
        }
        let value = SystemSurfaceIntentAnswer.money(amount, in: snapshot)
        return IntentDialog(LocalizedStringResource("You spent \(value) on \(name) this month.", table: "AppIntents"))
    }
}
