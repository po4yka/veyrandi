import AppIntents
import Foundation
import VeyrandiApplication

/// The common privacy gate of the read-only intents. They read the snapshot that the host app wrote and never write.
enum SystemSurfaceIntentAnswer {
    enum Gate {
        /// The answer is a fixed dialog: the app is locked, or no content is available.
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

    static var hidden: IntentDialog {
        IntentDialog(LocalizedStringResource("Amounts are hidden.", table: "AppIntents"))
    }

    static var incomplete: IntentDialog {
        IntentDialog(LocalizedStringResource("The total is incomplete. Open Veyrandi to see it.", table: "AppIntents"))
    }

    /// An exact amount in the snapshot locale.
    static func money(_ amount: SystemSurfaceAmount, in snapshot: SystemSurfaceSnapshot) -> String {
        SystemSurfaceText(localeIdentifier: snapshot.localeIdentifier).money(amount, precision: .exact)
    }
}
