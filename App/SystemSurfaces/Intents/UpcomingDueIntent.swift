import AppIntents
import Foundation
// swiftlint:disable:next unused_import
import SwiftUI  // result(dialog:view:); the analyzer does not see this member import.
import VeyrandiApplication

/// An upcoming payment title of the snapshot, such as "Rent". The identifier is the title, so the same payment keeps
/// its entity from one occurrence to the next.
struct UpcomingPaymentEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Upcoming payment", table: "AppIntents"))
    static let defaultQuery = UpcomingPaymentQuery()

    let id: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(id)") }
}

/// Offers only the titles of an open snapshot. A locked or unavailable snapshot offers none.
struct UpcomingPaymentQuery: EntityStringQuery {
    private func titles() -> [UpcomingPaymentEntity] {
        guard case .ready(let content) = SystemSurfaceSnapshotReader.read()?.state else { return [] }
        return content.upcoming.titles.map(UpcomingPaymentEntity.init)
    }

    func entities(for identifiers: [String]) async throws -> [UpcomingPaymentEntity] {
        titles().filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [UpcomingPaymentEntity] {
        titles().filter { $0.id.localizedCaseInsensitiveContains(string) }
    }

    func suggestedEntities() async throws -> [UpcomingPaymentEntity] { titles() }
}

/// "When is rent due?": the date of the next occurrence, with the amount and the account when they may show.
struct UpcomingDueIntent: AppIntent {
    static let title = LocalizedStringResource("Payment due date", table: "AppIntents")
    static let description = IntentDescription(
        LocalizedStringResource("Tells when an upcoming payment is due.", table: "AppIntents"))
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static let supportedModes: IntentModes = .background

    @Parameter(title: LocalizedStringResource("Payment", table: "AppIntents"))
    var payment: UpcomingPaymentEntity

    static var parameterSummary: some ParameterSummary {
        Summary("When is \(\.$payment) due", table: "AppIntents")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let snapshot = SystemSurfaceSnapshotReader.read()
        return .result(
            dialog: dialog(snapshot), view: SystemSurfaceSnippetView(snapshot: snapshot, kind: .due(title: payment.id)))
    }

    private func dialog(_ stored: SystemSurfaceSnapshot?) -> IntentDialog {
        switch SystemSurfaceIntentAnswer.gate(stored) {
        case .closed(let dialog):
            return dialog
        case .open(let content, let snapshot):
            guard let item = SystemSurfaceSnippetAnswer.nextDue(payment.id, in: content, snapshot: snapshot) else {
                return IntentDialog(
                    LocalizedStringResource(
                        "Nothing named \(payment.id) is due in the next 14 days.", table: "AppIntents"))
            }
            let date = SystemSurfaceText(localeIdentifier: snapshot.localeIdentifier).dayMonth(item.date)
            if !snapshot.amountsHidden, let amount = item.amount {
                let value = SystemSurfaceIntentAnswer.money(amount, in: snapshot)
                return IntentDialog(
                    LocalizedStringResource("\(item.title) of \(value) is due on \(date).", table: "AppIntents"))
            }
            return IntentDialog(LocalizedStringResource("\(item.title) is due on \(date).", table: "AppIntents"))
        }
    }
}
