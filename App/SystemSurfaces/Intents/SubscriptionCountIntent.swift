import AppIntents
import Foundation
// swiftlint:disable:next unused_import
import SwiftUI  // result(dialog:view:); the analyzer does not see this member import.
import VeyrandiApplication

/// "How many subscriptions?": the number of active subscriptions. The count stays in hidden mode.
struct SubscriptionCountIntent: AppIntent {
    static let title = LocalizedStringResource("Subscription count", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Tells how many active subscriptions you have.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .background

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let snapshot = SystemSurfaceSnapshotReader.read()
        return .result(
            dialog: dialog(snapshot), view: SystemSurfaceSnippetView(snapshot: snapshot, kind: .subscriptionCount))
    }

    private func dialog(_ stored: SystemSurfaceSnapshot?) -> IntentDialog {
        switch SystemSurfaceIntentAnswer.gate(stored) {
        case .closed(let dialog):
            return dialog
        case .open(let content, _):
            let count = content.subscriptions.activeCount
            return IntentDialog(
                LocalizedStringResource("You have \(count) active subscriptions.", table: "AppIntents"))
        }
    }
}

/// The phrases that start the read-only intents. Each phrase names the app.
struct VeyrandiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: BudgetRemainingIntent(),
            phrases: [
                "What is my budget left in \(.applicationName)",
                "How much budget is left in \(.applicationName)",
                "\(.applicationName) budget left",
            ],
            shortTitle: LocalizedStringResource("Budget left", table: "AppIntents"), systemImageName: "chart.pie")
        AppShortcut(
            intent: CategorySpendingIntent(),
            phrases: [
                "How much did I spend on \(\.$category) this month in \(.applicationName)",
                "\(.applicationName) spending on \(\.$category)",
                "Category spending in \(.applicationName)",
            ],
            shortTitle: LocalizedStringResource("Category spending", table: "AppIntents"),
            systemImageName: "cart")
        AppShortcut(
            intent: SubscriptionCountIntent(),
            phrases: [
                "How many subscriptions do I have in \(.applicationName)",
                "\(.applicationName) subscription count",
            ],
            shortTitle: LocalizedStringResource("Subscription count", table: "AppIntents"),
            systemImageName: "repeat")
        AppShortcut(
            intent: UpcomingDueIntent(),
            phrases: [
                "When is \(\.$payment) due in \(.applicationName)",
                "\(.applicationName) when is \(\.$payment) due",
            ],
            shortTitle: LocalizedStringResource("Payment due date", table: "AppIntents"),
            systemImageName: "calendar.badge.clock")
        AppShortcut(
            intent: RecordExpenseIntent(),
            phrases: ["Record an expense in \(.applicationName)", "\(.applicationName) new expense"],
            shortTitle: LocalizedStringResource("Record expense", table: "AppIntents"),
            systemImageName: "minus.circle")
        AppShortcut(
            intent: RecordIncomeIntent(),
            phrases: ["Record income in \(.applicationName)", "\(.applicationName) new income"],
            shortTitle: LocalizedStringResource("Record income", table: "AppIntents"),
            systemImageName: "plus.circle")
        AppShortcut(
            intent: RecordTransferIntent(),
            phrases: ["Record a transfer in \(.applicationName)", "\(.applicationName) new transfer"],
            shortTitle: LocalizedStringResource("Record transfer", table: "AppIntents"),
            systemImageName: "arrow.left.arrow.right.circle")
        AppShortcut(
            intent: CheckPurchaseIntent(),
            phrases: ["Check a purchase in \(.applicationName)", "\(.applicationName) check a purchase"],
            shortTitle: LocalizedStringResource("Check a purchase", table: "AppIntents"), systemImageName: "cart")
        AppShortcut(
            intent: FindFinanceItemsIntent(),
            phrases: ["Find finance items in \(.applicationName)", "\(.applicationName) find items"],
            shortTitle: LocalizedStringResource("Find finance items", table: "AppIntents"),
            systemImageName: "magnifyingglass")
    }
}
