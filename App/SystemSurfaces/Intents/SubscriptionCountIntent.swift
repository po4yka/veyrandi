import AppIntents
import Foundation
import SwiftUI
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
    }
}
