import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiPersistence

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
        let submission = NativeMessageCaptureStore.submit(
            text, spaceID: NativeWalletInboxLocation.activeSpace(namespace: nil), receivedAt: Date(),
            to: NativeMessageCaptureLocation.store)
        let dialog: LocalizedStringResource
        switch submission {
        case .unavailable:
            dialog = LocalizedStringResource("The message could not be saved.", table: "AppIntents")
        case .noAmount(false):
            dialog = LocalizedStringResource("Amount not available. Nothing was saved.", table: "AppIntents")
        case .noAmount(true):
            dialog = LocalizedStringResource(
                "The message was too long. No amount was found in the part read. Nothing was saved.",
                table: "AppIntents")
        case .saved(false):
            dialog = LocalizedStringResource("Saved for review in Veyrandi. Not confirmed.", table: "AppIntents")
        case .saved(true):
            dialog = LocalizedStringResource(
                "Only the start of the message was saved for review in Veyrandi. Not confirmed.", table: "AppIntents")
        }
        return .result(dialog: IntentDialog(dialog))
    }
}

enum NativeMessageCaptureLocation {
    static var store: NativeMessageCaptureStore? { NativeMessageCaptureStore.shared(now: Date.init) }
}
