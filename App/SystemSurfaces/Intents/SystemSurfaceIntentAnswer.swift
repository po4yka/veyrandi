import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore

enum SystemSurfaceIntentAnswer {
    static var snapshot: SystemSurfaceSnapshot? {
        #if os(macOS)
            NativeAutomationCatalogStore.snapshot
        #else
            SystemSurfaceSnapshotReader.read()
        #endif
    }

    enum Gate {
        case closed(IntentDialog)
        case open(SystemSurfaceContent, SystemSurfaceSnapshot)
    }

    static func gate(_ snapshot: SystemSurfaceSnapshot?) -> Gate {
        guard let snapshot else {
            return .closed(IntentDialog(LocalizedStringResource("Open Veyrandi to see this.", table: "AppIntents")))
        }
        switch snapshot.state {
        case .locked:
            return .closed(
                IntentDialog(LocalizedStringResource("Open Veyrandi to unlock it.", table: "AppIntents")))
        case .unavailable:
            return .closed(IntentDialog(LocalizedStringResource("Open Veyrandi to see this.", table: "AppIntents")))
        case .ready(let content):
            return .open(content, snapshot)
        }
    }

    static func current(
        _ snapshot: SystemSurfaceSnapshot?, for kind: SystemSurfaceSnippetView.Kind, now: Date = Date()
    ) -> SystemSurfaceSnapshot? {
        guard let snapshot, case .ready(let content) = snapshot.state,
            let today = SystemSurfaceSnippetAnswer.today(snapshot, now: now)
        else { return snapshot }
        switch kind {
        case .budgetRemaining:
            if let budget = content.budget, !budget.period.contains(today) { return nil }
        case .categorySpending:
            if today.year != snapshot.day.year || today.month != snapshot.day.month { return nil }
        case .subscriptionCount, .due: break
        }
        return snapshot
    }

    static var hidden: IntentDialog {
        IntentDialog(LocalizedStringResource("Amounts are hidden.", table: "AppIntents"))
    }

    static var incomplete: IntentDialog {
        IntentDialog(LocalizedStringResource("The total is incomplete. Open Veyrandi to see it.", table: "AppIntents"))
    }

    static func money(_ amount: SystemSurfaceAmount, in snapshot: SystemSurfaceSnapshot) -> String {
        SystemSurfaceText(localeIdentifier: snapshot.localeIdentifier).money(amount, precision: .exact)
    }
}
