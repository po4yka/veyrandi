import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Finds bounded finance items in a selected book. It reads the catalog of the host app and writes nothing.
struct FindFinanceItemsIntent: AppIntent {
    static let title = LocalizedStringResource("Find finance items", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Finds records, accounts, categories, budgets, goals, services, or due items. It changes nothing.",
            table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Book", table: "AppIntents"))
    var book: FinanceBookEntity

    @Parameter(title: LocalizedStringResource("Item type", table: "AppIntents"))
    var kind: FinanceItemKind

    @Parameter(title: LocalizedStringResource("Text", table: "AppIntents"))
    var text: String?

    @Parameter(title: LocalizedStringResource("From", table: "AppIntents"), kind: .date)
    var from: Date?

    @Parameter(title: LocalizedStringResource("To", table: "AppIntents"), kind: .date)
    var through: Date?

    @Parameter(
        title: LocalizedStringResource("Limit", table: "AppIntents"), default: 20,
        controlStyle: .field, inclusiveRange: (1, 100))
    var limit: Int

    func perform() async throws -> some IntentResult & ReturnsValue<[FinanceItemEntity]> & ProvidesDialog {
        guard let catalog = NativeAutomationCatalogStore.read(), catalog.spaceID == book.id else {
            return .result(
                value: [],
                dialog: IntentDialog(
                    LocalizedStringResource(
                        "Open this book in Veyrandi, then try again. The app lock closes this action.",
                        table: "AppIntents")))
        }
        let timeZone = TimeZone.current
        let filter = NativeAutomationCatalog.Filter(
            kind: kind.catalogKind, text: text,
            from: from.flatMap { SystemSurfaceDisplay.financialDay($0, timeZone: timeZone) },
            through: through.flatMap { SystemSurfaceDisplay.financialDay($0, timeZone: timeZone) }, limit: limit)
        let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: timeZone)
        let result = catalog.find(filter, today: today)
        return .result(
            value: result.items.map { FinanceItemEntity($0, timeZone: timeZone) },
            dialog: Self.dialog(result))
    }

    private static func dialog(_ result: NativeAutomationCatalog.FindResult) -> IntentDialog {
        let count = result.items.count
        if count == 0 {
            let text: LocalizedStringResource =
                result.truncated
                ? LocalizedStringResource("Nothing found in the newest records.", table: "AppIntents")
                : LocalizedStringResource("Nothing found.", table: "AppIntents")
            return IntentDialog(text)
        }
        if result.truncated {
            return IntentDialog(
                LocalizedStringResource("Showing the first \(count). There are more.", table: "AppIntents"))
        }
        if result.amountsHidden || result.totals.isEmpty {
            return IntentDialog(LocalizedStringResource("Found \(count).", table: "AppIntents"))
        }
        let totals = result.totals.map(FinanceAmountText.exact).formatted(.list(type: .and))
        return IntentDialog(LocalizedStringResource("Found \(count). Total: \(totals).", table: "AppIntents"))
    }
}
