import AppIntents
import Foundation
import VeyrandiApplication

/// "Capture a bank message" for a Shortcuts Message automation (bank notifications, F-226). The text waits in a
/// protected file until the book opens; the app turns it into unsaved drafts that the person reviews. The reply is
/// generic, so a locked device shows no amount.
struct CaptureMessageIntent: AppIntent {
    static let title = LocalizedStringResource("Capture a bank message", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Reads a payment from the text of a bank message. You review and save it in Veyrandi.",
            table: "AppIntents"))
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Message", table: "AppIntents"))
    var message: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let store = NativeMessageCaptureLocation.store else {
            return .result(
                dialog: IntentDialog(LocalizedStringResource("The message could not be saved.", table: "AppIntents")))
        }
        let request = NativeMessageCaptureRequest(
            spaceID: NativeWalletInboxLocation.activeSpace(namespace: nil), text: text, receivedAt: Date())
        do {
            try store.add(request)
        } catch {
            return .result(
                dialog: IntentDialog(LocalizedStringResource("The message could not be saved.", table: "AppIntents")))
        }
        return .result(
            dialog: IntentDialog(
                LocalizedStringResource("Saved for review in Veyrandi. Not confirmed.", table: "AppIntents")))
    }
}

enum NativeMessageCaptureLocation {
    /// The share extension writes to the same inbox, so the app reads one place.
    static var store: NativeMessageCaptureStore? { NativeMessageCaptureStore.shared }
}
