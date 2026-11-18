import AppIntents
import Foundation
import VeyrandiApplication
import VeyrandiCore

/// "Record a Wallet payment" for a Shortcuts transaction automation (F-019). It saves a draft for review and
/// changes no total. A repeat of the same payment is one draft. The reply is generic, so a locked device shows
/// no amount (F-268). An event with no amount saves no draft, because a draft needs an amount, and the reply says so.
struct RecordWalletPaymentIntent: AppIntent {
    static let title = LocalizedStringResource("Record a Wallet payment", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource(
            "Saves a Wallet payment for review in Veyrandi. It is not confirmed until you review it.",
            table: "AppIntents"))
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Amount", table: "AppIntents"))
    var amount: IntentCurrencyAmount?

    @Parameter(title: LocalizedStringResource("Merchant", table: "AppIntents"))
    var merchant: String

    @Parameter(title: LocalizedStringResource("Card", table: "AppIntents"))
    var card: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = amount.map { NSDecimalNumber(decimal: $0.amount).stringValue }
        guard let payment = NativePurchaseSnippet.amount(text, currency: amount?.currencyCode) else {
            return .result(
                dialog: IntentDialog(
                    LocalizedStringResource("Amount not available. Nothing was saved.", table: "AppIntents")))
        }
        guard let inbox = NativeWalletInboxLocation.inbox(namespace: nil) else {
            return .result(
                dialog: IntentDialog(LocalizedStringResource("The payment could not be saved.", table: "AppIntents")))
        }
        let entry = NativeWalletInboxEntry(
            amount: payment.amount.canonicalString, currency: payment.currency.code,
            merchant: merchant, card: card ?? "", capturedAt: Date(), timeZoneIdentifier: TimeZone.current.identifier,
            spaceID: NativeWalletInboxLocation.activeSpace(namespace: nil))
        guard (try? entry.capture()) != nil, (try? inbox.append(entry)) != nil else {
            return .result(
                dialog: IntentDialog(LocalizedStringResource("The payment could not be saved.", table: "AppIntents")))
        }
        return .result(dialog: Self.reply(merchant: merchant, amount: entry))
    }

    /// The amount and the merchant only when the app is unlocked, amounts are shown, and the person chose names and
    /// amounts for system surfaces; otherwise generic text.
    static func reply(merchant: String, amount entry: NativeWalletInboxEntry) -> IntentDialog {
        guard
            // A snapshot of an earlier budget period would state a wrong amount left.
            case .open(let content, let snapshot) = SystemSurfaceIntentAnswer.gate(
                SystemSurfaceIntentAnswer.current(SystemSurfaceSnapshotReader.read(), for: .budgetRemaining)),
            !snapshot.amountsHidden, snapshot.lockScreenOutput == .namesAndAmounts,
            let money = try? entry.capture().amount
        else {
            return IntentDialog(
                LocalizedStringResource("Payment saved for review. Not confirmed.", table: "AppIntents"))
        }
        let locale = Locale(identifier: snapshot.localeIdentifier)
        let text = money.amount.decimalValue.formatted(.currency(code: money.currency.code).locale(locale))
        if let budget = content.budget, let left = try? NativeWalletReply.left(after: money, in: budget) {
            let leftText = left.amount.decimalValue.formatted(.currency(code: left.currency.code).locale(locale))
            if let today = SystemSurfaceSnippetAnswer.today(snapshot),
                let perDay = try? NativeWalletReply.allowance(after: money, in: budget, today: today)
            {
                let name = budget.name
                let daily = perDay.amount.decimalValue.formatted(.currency(code: perDay.currency.code).locale(locale))
                return IntentDialog(
                    LocalizedStringResource(
                        "\(text) at \(merchant) · \(leftText) left in \(name) · \(daily) a day · Not confirmed",
                        table: "AppIntents"))
            }
            return IntentDialog(
                LocalizedStringResource(
                    "\(text) at \(merchant) · \(leftText) left in \(budget.name) · Not confirmed", table: "AppIntents"))
        }
        return IntentDialog(
            LocalizedStringResource("\(text) at \(merchant) · Not confirmed", table: "AppIntents"))
    }
}
