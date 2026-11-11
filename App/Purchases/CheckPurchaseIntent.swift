import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// "Check a purchase" (F-267): opens Veyrandi with the check of the item and price. The check writes nothing; only
/// Buy now, Wait, or Skip in the app writes a decision.
struct CheckPurchaseIntent: AppIntent {
    static let title = LocalizedStringResource("Check a purchase", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Opens a purchase check with the item and price. Nothing is saved until you decide.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: LocalizedStringResource("Item", table: "AppIntents"))
    var item: String

    @Parameter(title: LocalizedStringResource("Price", table: "AppIntents"))
    var price: IntentCurrencyAmount?

    @MainActor
    func perform() async throws -> some IntentResult {
        let money = price.flatMap { amount -> Money? in
            guard amount.amount > 0, let currency = try? Currency(code: amount.currencyCode),
                let value = try? ExactDecimal(NSDecimalNumber(decimal: amount.amount).stringValue)
            else { return nil }
            return Money(value, currency: currency)
        }
        NativePurchaseCheckRequests.shared.receive(
            .init(name: item.trimmingCharacters(in: .whitespacesAndNewlines), price: money))
        return .result()
    }
}
