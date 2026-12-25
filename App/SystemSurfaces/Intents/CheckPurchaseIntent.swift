import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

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

    @Parameter(title: LocalizedStringResource("Category", table: "AppIntents"))
    var category: FinanceCategoryEntity?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = price.map { NSDecimalNumber(decimal: $0.amount).stringValue }
        guard let money = NativePurchaseSnippet.amount(text, currency: price?.currencyCode) else {
            throw $price.needsValueError(
                IntentDialog(LocalizedStringResource("What is the price?", table: "AppIntents")))
        }
        var chosen = category
        if chosen == nil {
            do {
                chosen = try await $category.requestValue(
                    IntentDialog(LocalizedStringResource("Which category?", table: "AppIntents")))
            } catch {
                NativeFailureLog.record("purchase check category prompt", error)
            }
        }
        let request = NativePurchaseCheckPrefill(
            name: item.trimmingCharacters(in: .whitespacesAndNewlines), price: money,
            category: chosen.map { .init($0.id) })
        let snippet = NativePurchaseCheckRequests.shared.preview?(request) ?? .generic
        NativePurchaseCheckRequests.shared.receive(request)
        return .result(dialog: Self.dialog(snippet, locale: .current))
    }

    static func dialog(_ snippet: NativePurchaseSnippet, locale: Locale) -> IntentDialog {
        guard case .preview(let envelope, let allowance, let actions) = snippet else {
            return IntentDialog(
                LocalizedStringResource("Your check is ready in Veyrandi.", table: "AppIntents"))
        }
        func money(_ value: Money) -> String {
            value.amount.decimalValue.formatted(
                .currency(code: value.currency.code).precision(.fractionLength(value.currency.minorUnits))
                    .locale(locale))
        }
        var lines = [String(localized: budgetLine(envelope, money: money, locale: locale))]
        if case .value(let value) = allowance {
            if let short = value.shortBy {
                lines.append(
                    String(
                        localized: LocalizedStringResource(
                            "\(money(value.perDay)) a day · Short by \(money(short)).", table: "AppIntents")))
            } else {
                lines.append(
                    String(
                        localized: LocalizedStringResource(
                            "From \(money(value.before)) to \(money(value.perDay)) a day.", table: "AppIntents")))
            }
        }
        let waits = actions.contains { if case .wait = $0 { true } else { false } }
        lines.append(
            String(
                localized: waits
                    ? LocalizedStringResource("Buy now, Wait, or Skip in Veyrandi.", table: "AppIntents")
                    : LocalizedStringResource("Buy now or Skip in Veyrandi.", table: "AppIntents")))
        return IntentDialog(stringLiteral: lines.joined(separator: " "))
    }

    private static func budgetLine(
        _ envelope: NativeCheckLine<NativeEnvelopeAfter>, money: (Money) -> String, locale: Locale
    ) -> LocalizedStringResource {
        switch envelope {
        case .value(let value):
            let (name, left) = (value.envelope.name, money(value.envelope.remaining))
            if value.after.isNegative {
                let over = value.after.negated()
                return LocalizedStringResource(
                    "\(name): \(left) left · Over by \(money(over)) after.", table: "AppIntents")
            } else {
                return LocalizedStringResource(
                    "\(name): \(left) left · \(money(value.after)) left after.", table: "AppIntents")
            }
        case .unavailable(.chooseCategory):
            return LocalizedStringResource("Budget not available: Choose a category.", table: "AppIntents")
        case .unavailable(.noBudget):
            return LocalizedStringResource(
                "Budget not available: No budget covers this category.", table: "AppIntents")
        case .unavailable(.missingRate(let rate)):
            let sources = rate.sources.map(\.code).formatted(.list(type: .or).locale(locale))
            return LocalizedStringResource(
                "Budget not available: No \(sources) to \(rate.target.code) rate.", table: "AppIntents")
        case .unavailable:
            return LocalizedStringResource("Budget not available.", table: "AppIntents")
        }
    }
}
