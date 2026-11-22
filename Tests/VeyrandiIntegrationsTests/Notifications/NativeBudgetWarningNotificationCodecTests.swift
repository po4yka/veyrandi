import Foundation
import Testing
import UserNotifications
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

/// The budget warning text: one envelope in the title, one status and one amount in the body (DESIGN.md §12).
struct BudgetWarningTextTests {
    private let shown = SystemSurfaceBudgetWarning.Disclosure.shown(
        envelope: "Transport", over: try! Money("66.22", currency: .eur))  // swiftlint:disable:this force_try

    @Test func theWarningNamesTheEnvelopeAndTheOverspend() {
        let english = Locale(identifier: "en_US")
        let russian = Locale(identifier: "ru_RU")
        #expect(NativeBudgetWarningNotificationCodec.title(shown, locale: english) == "Transport envelope")
        #expect(NativeBudgetWarningNotificationCodec.body(shown, locale: english) == "Over by €66.22 in this period.")
        #expect(NativeBudgetWarningNotificationCodec.title(shown, locale: russian) == "Конверт «Transport»")
        #expect(
            NativeBudgetWarningNotificationCodec.body(shown, locale: russian)
                == "Перерасход 66,22\u{00A0}€ в этом периоде.")
    }

    @Test func theGenericWarningGivesOnlyTheKindOfFact() {
        let english = Locale(identifier: "en_US")
        #expect(NativeBudgetWarningNotificationCodec.title(.generic, locale: english) == "Budget")
        #expect(
            NativeBudgetWarningNotificationCodec.body(.generic, locale: english) == "An envelope is over its limit.")
    }
    @Test func revocationKeepsGenericAndUnrelatedRequests() {
        let namespace = UUID()
        func request(_ id: String, details: Bool?) -> UNNotificationRequest {
            let content = UNMutableNotificationContent()
            if let details { content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = details }
            return UNNotificationRequest(identifier: id, content: content, trigger: nil)
        }
        let due = NativeUpcomingDueNotificationCodec.prefix(namespace: namespace) + "due.planned"
        let budget = NativeBudgetWarningNotificationCodec.base + namespace.uuidString + ".warn.envelope"
        #expect(NativeFinancialNotificationPrivacy.requiresRemoval(request(due, details: true), namespace: namespace))
        #expect(NativeFinancialNotificationPrivacy.requiresRemoval(request(budget, details: nil), namespace: namespace))
        #expect(
            !NativeFinancialNotificationPrivacy.requiresRemoval(request(budget, details: false), namespace: namespace))
        #expect(!NativeFinancialNotificationPrivacy.requiresRemoval(request(budget, details: true), namespace: nil))
        #expect(
            !NativeFinancialNotificationPrivacy.requiresRemoval(request("daily", details: true), namespace: namespace))
    }
}
