import AppIntents
import VeyrandiApplication

struct OpenShoppingListIntent: AppIntent {
    static let title = LocalizedStringResource("Open shopping list", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Opens your newest open shopping list.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .foreground

    @MainActor
    func perform() async throws -> some IntentResult {
        SystemSurfaceLinkInbox.shared.receive(SystemSurfaceLink.shoppingList(spaceID: nil, listID: nil).url)
        return .result()
    }
}
