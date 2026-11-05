import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

@Suite("Upcoming-due notification text")
struct NativeUpcomingDueNotificationCodecTests {
    private let english = Locale(identifier: "en_US")
    private let russian = Locale(identifier: "ru_RU")

    @Test("Generic text has no name and no amount")
    func genericText() {
        #expect(NativeUpcomingDueNotificationCodec.title(.generic, language: .english) == "Planned payment")
        #expect(NativeUpcomingDueNotificationCodec.body(.generic, locale: english) == "Due tomorrow.")
        #expect(NativeUpcomingDueNotificationCodec.title(.generic, language: .russian) == "Плановый платёж")
        #expect(NativeUpcomingDueNotificationCodec.body(.generic, locale: russian) == "Срок завтра.")
    }

    @Test("Shown text names the payment, the amount, and the account")
    func shownText() throws {
        let amount = SystemSurfaceAmount(try Money("850.00", currency: Currency(code: "EUR")))
        let withAccount = SystemSurfaceDueReminder.Disclosure.shown(
            title: "Rent", amount: amount, accountName: "Everyday")
        #expect(NativeUpcomingDueNotificationCodec.title(withAccount, language: .english) == "Rent is due tomorrow")
        #expect(NativeUpcomingDueNotificationCodec.body(withAccount, locale: english) == "€850.00 from Everyday.")
        #expect(NativeUpcomingDueNotificationCodec.title(withAccount, language: .russian) == "Завтра платёж: Rent")
        #expect(
            NativeUpcomingDueNotificationCodec.body(withAccount, locale: russian)
                == "850,00\u{00A0}€ со счёта Everyday.")
        let withoutAccount = SystemSurfaceDueReminder.Disclosure.shown(title: "Rent", amount: amount, accountName: nil)
        #expect(NativeUpcomingDueNotificationCodec.body(withoutAccount, locale: english) == "€850.00.")
    }

    @Test("An estimated amount keeps its mark")
    func estimatedAmount() throws {
        let amount = SystemSurfaceAmount(try Money("12", currency: Currency(code: "EUR")), isEstimated: true)
        #expect(NativeUpcomingDueNotificationCodec.money(amount, locale: english) == "≈\u{00A0}€12.00")
    }

    @Test("Hidden text keeps the account and drops the amount")
    func hiddenText() {
        let withAccount = SystemSurfaceDueReminder.Disclosure.hidden(title: "Rent", accountName: "Everyday")
        #expect(
            NativeUpcomingDueNotificationCodec.body(withAccount, locale: english)
                == "From Everyday. Amounts are hidden.")
        #expect(
            NativeUpcomingDueNotificationCodec.body(withAccount, locale: russian) == "Со счёта Everyday. Суммы скрыты.")
        let withoutAccount = SystemSurfaceDueReminder.Disclosure.hidden(title: "Rent", accountName: nil)
        #expect(NativeUpcomingDueNotificationCodec.body(withoutAccount, locale: english) == "Amounts are hidden.")
        #expect(NativeUpcomingDueNotificationCodec.body(withoutAccount, locale: russian) == "Суммы скрыты.")
    }

    @Test("The reminder fires at 09:00 local time on its fire day, and never in the past")
    func fireTime() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let reminder = try SystemSurfaceDueReminder.reminders(
            fixture(), day: FinancialDate(year: 2026, month: 9, day: 24), amountsHidden: false, appLocked: false,
            showAmounts: false
        ).first
        let due = try #require(reminder)
        let before = try #require(ISO8601DateFormatter().date(from: "2026-09-25T04:59:00Z"))
        let components = try #require(NativeUpcomingDueNotificationCodec.fireDate(due, timeZone: zone, now: before))
        #expect([components.year, components.month, components.day] == [2026, 9, 25])
        #expect(components.hour == 9 && components.minute == 0 && components.timeZone == zone)
        let after = try #require(ISO8601DateFormatter().date(from: "2026-09-25T05:00:00Z"))
        #expect(NativeUpcomingDueNotificationCodec.fireDate(due, timeZone: zone, now: after) == nil)
    }

    @Test("Owned identifiers never match the daily logging request or another namespace")
    func ownership() {
        let namespace = UUID()
        let real = "dev.po4yka.veyrandi.upcoming-due.due.subscription.1"
        #expect(NativeUpcomingDueNotificationCodec.owns(real, namespace: nil))
        #expect(!NativeUpcomingDueNotificationCodec.owns("dev.po4yka.veyrandi.daily-logging", namespace: nil))
        let isolated = "dev.po4yka.veyrandi.upcoming-due.\(namespace.uuidString).due.subscription.1"
        #expect(!NativeUpcomingDueNotificationCodec.owns(isolated, namespace: nil))
        #expect(NativeUpcomingDueNotificationCodec.owns(isolated, namespace: namespace))
        #expect(!NativeUpcomingDueNotificationCodec.owns(real, namespace: namespace))
    }

    private func fixture() throws -> SystemSurfaceContent {
        let date = try FinancialDate(year: 2026, month: 9, day: 26)
        let item = SystemSurfaceUpcoming.Item(
            id: "subscription:1", date: date, title: "Weekly groceries", amount: nil, kind: .subscription,
            eventID: nil, subscriptionID: UUID(), accountName: nil)
        return SystemSurfaceContent(
            spaceID: UUID(), spaceName: "Personal", reportingCurrency: "EUR", cashFlow: nil, budgets: [],
            accounts: nil, upcoming: .init(horizonEnd: date, total: nil, items: [item]), netWorth: nil, trips: [],
            subscriptions: .init(activeCount: 1, monthlyCost: nil))
    }
}
