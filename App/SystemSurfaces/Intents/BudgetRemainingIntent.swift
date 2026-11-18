import AppIntents
import Foundation
// swiftlint:disable:next unused_import
import SwiftUI  // result(dialog:view:); the analyzer does not see this member import.
import VeyrandiApplication
import VeyrandiCore

/// "What is my budget left?": the remaining amount of the main budget.
struct BudgetRemainingIntent: AppIntent {
    static let title = LocalizedStringResource("Budget left", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Tells the amount left in your main budget.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .background

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let snapshot = SystemSurfaceIntentAnswer.current(SystemSurfaceSnapshotReader.read(), for: .budgetRemaining)
        return .result(
            dialog: dialog(snapshot), view: SystemSurfaceSnippetView(snapshot: snapshot, kind: .budgetRemaining))
    }

    private func dialog(_ stored: SystemSurfaceSnapshot?) -> IntentDialog {
        let content: SystemSurfaceContent, snapshot: SystemSurfaceSnapshot
        switch SystemSurfaceIntentAnswer.gate(stored) {
        case .closed(let dialog): return dialog
        case .open(let value, let read): (content, snapshot) = (value, read)
        }
        guard let budget = content.budget else {
            return IntentDialog(LocalizedStringResource("You have no budget yet.", table: "AppIntents"))
        }
        if snapshot.amountsHidden { return SystemSurfaceIntentAnswer.hidden }
        guard let remaining = budget.remaining else { return SystemSurfaceIntentAnswer.incomplete }
        if remaining.money.isNegative {
            guard let magnitude = try? remaining.money.negated() else { return SystemSurfaceIntentAnswer.incomplete }
            let over = SystemSurfaceAmount(magnitude, isEstimated: remaining.isEstimated)
            let value = SystemSurfaceIntentAnswer.money(over, in: snapshot)
            return IntentDialog(LocalizedStringResource("\(budget.name) is over by \(value).", table: "AppIntents"))
        }
        let value = SystemSurfaceIntentAnswer.money(remaining, in: snapshot)
        return IntentDialog(LocalizedStringResource("\(value) left in \(budget.name).", table: "AppIntents"))
    }
}
