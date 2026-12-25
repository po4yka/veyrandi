import AppIntents
import Foundation
// swiftlint:disable:next unused_import
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct UpcomingPaymentEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Upcoming payment", table: "AppIntents"))
    static let defaultQuery = UpcomingPaymentQuery()

    let id: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(id)") }
}

struct UpcomingPaymentQuery: EntityStringQuery {
    private func titles() -> [UpcomingPaymentEntity] {
        guard case .ready(let content) = SystemSurfaceIntentAnswer.snapshot?.state else { return [] }
        return content.upcoming.titles.map(UpcomingPaymentEntity.init)
    }

    func entities(for identifiers: [String]) async throws -> [UpcomingPaymentEntity] {
        titles().filter { identifiers.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [UpcomingPaymentEntity] {
        titles().filter { $0.id.containsInSearch(string) }
    }

    func suggestedEntities() async throws -> [UpcomingPaymentEntity] { titles() }
}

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
        let snapshot = SystemSurfaceIntentAnswer.snapshot
        let answer: SystemSurfaceUpcoming.DueAnswer
        if let snapshot, case .ready(let content) = snapshot.state,
            let today = SystemSurfaceSnippetAnswer.today(snapshot)
        {
            answer = content.upcoming.answer(titled: payment.id, on: today, snapshotDay: snapshot.day)
        } else {
            answer = .needsUpdate
        }
        let hidden = snapshot?.amountsHidden == true
        let title = NativeNameMask.name(payment.id, hidden: hidden)
        let shown = answer.maskingNames(hidden: hidden)
        return .result(
            dialog: dialog(snapshot, title: title, answer: shown),
            view: SystemSurfaceSnippetView(snapshot: snapshot, kind: .due(title: title, answer: shown)))
    }

    private func dialog(
        _ stored: SystemSurfaceSnapshot?, title: String, answer: SystemSurfaceUpcoming.DueAnswer
    ) -> IntentDialog {
        switch SystemSurfaceIntentAnswer.gate(stored) {
        case .closed(let dialog):
            return dialog
        case .open(_, let snapshot):
            let item: SystemSurfaceUpcoming.Item
            switch answer {
            case .payment(let value): item = value
            case .needsUpdate:
                return IntentDialog(LocalizedStringResource("Open Veyrandi to see this.", table: "AppIntents"))
            case .noneDue:
                return IntentDialog(
                    LocalizedStringResource(
                        "Nothing named \(title) is due in the next 14 days.", table: "AppIntents"))
            }
            let date = SystemSurfaceText(localeIdentifier: snapshot.localeIdentifier).spokenDayMonth(item.date)
            if !snapshot.amountsHidden, let amount = item.amount {
                let value = SystemSurfaceIntentAnswer.money(amount, in: snapshot)
                return IntentDialog(
                    LocalizedStringResource("\(item.title) of \(value) is due on \(date).", table: "AppIntents"))
            }
            return IntentDialog(LocalizedStringResource("\(item.title) is due on \(date).", table: "AppIntents"))
        }
    }
}

extension SystemSurfaceUpcoming.DueAnswer {
    fileprivate func maskingNames(hidden: Bool) -> Self {
        guard hidden, case .payment(let item) = self else { return self }
        return .payment(
            .init(
                id: item.id, date: item.date, title: NativeNameMask.masked(item.title), amount: item.amount,
                kind: item.kind, eventID: item.eventID, subscriptionID: item.subscriptionID,
                accountName: item.accountName.map(NativeNameMask.masked)))
    }
}
