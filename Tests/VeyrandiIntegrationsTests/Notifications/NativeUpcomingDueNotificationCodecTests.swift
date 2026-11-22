import Foundation
import Testing
import UserNotifications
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

    @Test(
        "The text follows the lead time",
        arguments: [
            (1, "Rent is due tomorrow", "Завтра платёж: Rent", "Due tomorrow.", "Срок завтра."),
            (2, "Rent is due in 2 days", "Через 2 дня платёж: Rent", "Due in 2 days.", "Срок через 2 дня."),
            (3, "Rent is due in 3 days", "Через 3 дня платёж: Rent", "Due in 3 days.", "Срок через 3 дня."),
        ])
    func leadText(lead: Int, title: String, titleRU: String, body: String, bodyRU: String) {
        let named = SystemSurfaceDueReminder.Disclosure.shown(title: "Rent", amount: nil, accountName: nil)
        #expect(NativeUpcomingDueNotificationCodec.title(named, language: .english, leadDays: lead) == title)
        #expect(NativeUpcomingDueNotificationCodec.title(named, language: .russian, leadDays: lead) == titleRU)
        #expect(NativeUpcomingDueNotificationCodec.body(.generic, locale: english, leadDays: lead) == body)
        #expect(NativeUpcomingDueNotificationCodec.body(.generic, locale: russian, leadDays: lead) == bodyRU)
    }

    @Test("The monthly review has no name and no amount")
    func monthlyReviewText() {
        #expect(NativeUpcomingDueNotificationCodec.title(.monthlyReview, language: .english) == "Monthly review")
        #expect(NativeUpcomingDueNotificationCodec.title(.monthlyReview, language: .russian) == "Обзор месяца")
        #expect(NativeUpcomingDueNotificationCodec.body(.monthlyReview, locale: english) == "Last month is ready.")
        #expect(NativeUpcomingDueNotificationCodec.body(.monthlyReview, locale: russian) == "Прошлый месяц готов.")
    }

    @Test("The fire time uses the chosen hour")
    func chosenHour() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let reminder = try SystemSurfaceDueReminder.reminders(
            fixture(), day: FinancialDate(year: 2026, month: 9, day: 24), amountsHidden: false, appLocked: false,
            showAmounts: false, plan: .init(hour: 18)
        ).first
        let due = try #require(reminder)
        let now = try #require(ISO8601DateFormatter().date(from: "2026-09-25T05:00:00Z"))
        let components = try #require(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: now))
            .components
        #expect(components.hour == 18 && components.minute == 0)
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
        let fire = try #require(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: before))
        let components = fire.components
        #expect([components.year, components.month, components.day] == [2026, 9, 25])
        #expect(components.hour == 9 && components.minute == 0 && components.timeZone == zone)
        #expect(fire.leadDays == 1)
        let after = try #require(ISO8601DateFormatter().date(from: "2026-09-25T05:00:00Z"))
        #expect(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: after) == nil)
    }

    /// The payment is due on 26 September and the lead is three days, so the first fire day is 23 September.
    @Test("A reminder whose hour is past fires on the next day before the due date, and only once")
    func lateFireTime() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let due = try #require(
            SystemSurfaceDueReminder.reminders(
                fixture(), day: FinancialDate(year: 2026, month: 9, day: 24), amountsHidden: false,
                appLocked: false, showAmounts: false, plan: .init(leadDays: 3)
            ).first)
        #expect(due.fireDay == (try FinancialDate(year: 2026, month: 9, day: 24)))
        // 10:00 in Tbilisi on 24 September: the hour of that day is past, so the reminder moves to 25 September.
        let now = try #require(ISO8601DateFormatter().date(from: "2026-09-24T06:00:00Z"))
        let fire = try #require(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: now))
        #expect([fire.components.month, fire.components.day, fire.components.hour] == [9, 25, 9])
        #expect(fire.leadDays == 1)
        let body = NativeUpcomingDueNotificationCodec.body(due.disclosure, locale: english, leadDays: fire.leadDays)
        #expect(body == "Due tomorrow.")
        // On 25 September after 09:00 no time before the due date is left.
        let last = try #require(ISO8601DateFormatter().date(from: "2026-09-25T06:00:00Z"))
        #expect(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: last) == nil)

        // A request that was added for the reminder and whose time has come is not added again.
        let none = NativeUpcomingDueNotificationCodec.schedule(
            [due], fired: [due.id: now.addingTimeInterval(-3_600)], timeZone: zone, now: now)
        #expect(none.isEmpty)
        // A request whose time is still ahead is added again; a replace removed the pending one.
        let again = NativeUpcomingDueNotificationCodec.schedule(
            [due], fired: [due.id: fire.date], timeZone: zone, now: now)
        #expect(again.map(\.fire) == [fire])
    }

    /// The payment is due on 26 September and the lead is one day at 09:00, so the only reminder hour is on
    /// 25 September.
    @Test("A payment added after the last reminder hour gets its reminder a short time later")
    func reminderAfterTheLastHour() throws {
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let day = try FinancialDate(year: 2026, month: 9, day: 25)
        let due = try #require(
            SystemSurfaceDueReminder.reminders(
                fixture(), day: day, amountsHidden: false, appLocked: false, showAmounts: false
            ).first)
        // 21:00:30 in Tbilisi on the day before the due date.
        let now = try #require(ISO8601DateFormatter().date(from: "2026-09-25T17:00:30Z"))
        #expect(NativeUpcomingDueNotificationCodec.fire(due, timeZone: zone, now: now) == nil)
        let fire = try #require(
            NativeUpcomingDueNotificationCodec.schedule([due], fired: [:], timeZone: zone, now: now).first?.fire)
        #expect(fire.date == ISO8601DateFormatter().date(from: "2026-09-25T17:16:00Z"))
        #expect([fire.components.day, fire.components.hour, fire.components.minute] == [25, 21, 16])
        #expect(fire.components.timeZone == zone && fire.leadDays == 1)
        // A publication two minutes later keeps the time of the pending request.
        let again = NativeUpcomingDueNotificationCodec.schedule(
            [due], fired: [due.id: fire.date], timeZone: zone, now: now.addingTimeInterval(120))
        #expect(again.map(\.fire) == [fire])
        // After that time the reminder is done.
        let done = NativeUpcomingDueNotificationCodec.schedule(
            [due], fired: [due.id: fire.date], timeZone: zone, now: fire.date.addingTimeInterval(1))
        #expect(done.isEmpty)
        // At 23:50 the time is on the due date, so no reminder is added.
        let night = try #require(ISO8601DateFormatter().date(from: "2026-09-25T19:50:00Z"))
        #expect(NativeUpcomingDueNotificationCodec.schedule([due], fired: [:], timeZone: zone, now: night).isEmpty)
        // The monthly review has its one hour only.
        let first = try FinancialDate(year: 2026, month: 10, day: 1)
        let review = try #require(
            SystemSurfaceDueReminder.reminders(
                fixture(), day: first, amountsHidden: false, appLocked: false, showAmounts: false,
                plan: .init(upcoming: false, renewals: false, monthlyReview: true)
            ).first)
        #expect(review.dueDate == first)
        let evening = try #require(ISO8601DateFormatter().date(from: "2026-10-01T17:00:00Z"))
        #expect(NativeUpcomingDueNotificationCodec.fire(review, timeZone: zone, now: evening) == nil)
        #expect(
            NativeUpcomingDueNotificationCodec.lateFire(review, pending: nil, timeZone: zone, now: evening) == nil)
    }

    @Test("A time that came while notifications were off leaves the fired record")
    func timeThatCameWhileNotificationsWereOff() throws {
        let suite = "veyrandi-fired-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let record = NativeFiredDueReminders(namespace: UUID(), defaults: defaults)
        let allowed = Date(timeIntervalSince1970: 1_790_000_000)
        #expect(record.permittedAt == nil)
        record.setPermitted(at: allowed)
        #expect(record.permittedAt == allowed)
        // "got" fired before the last publication that found notifications on; "missed" came after it.
        record.replace(["got": allowed.addingTimeInterval(-60), "missed": allowed.addingTimeInterval(3_600)])
        record.forgetUndelivered()
        #expect(record.times == ["got": allowed.addingTimeInterval(-60)])
        // With no allowed publication no time is evidence.
        let fresh = NativeFiredDueReminders(namespace: UUID(), defaults: defaults)
        fresh.replace(["missed": allowed])
        fresh.forgetUndelivered()
        #expect(fresh.times.isEmpty)
    }

    @Test("The fired record keeps the times in the defaults of its namespace")
    func firedRecord() throws {
        let suite = "veyrandi-fired-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let record = NativeFiredDueReminders(namespace: UUID(), defaults: defaults)
        #expect(record.times.isEmpty)
        let time = Date(timeIntervalSince1970: 1_790_000_000)
        record.replace(["due.subscription.1": time])
        #expect(record.times == ["due.subscription.1": time])
        record.replace([:])
        #expect(record.times.isEmpty)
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
            id: "subscription:1", date: date, title: "Weekly groceries", amount: nil, kind: .recorded,
            eventID: nil, subscriptionID: UUID(), accountName: nil)
        return SystemSurfaceContent(
            spaceID: UUID(), spaceName: "Personal", reportingCurrency: "EUR", cashFlow: nil, budgets: [],
            accounts: nil, upcoming: .init(horizonEnd: date, total: nil, items: [item]), netWorth: nil, trips: [],
            subscriptions: .init(activeCount: 1, monthlyCost: nil))
    }
}

struct UpcomingDueReplacementTests {
    @Test func anAddFailureRestoresTheSingleDisplacedReminder() async {
        struct Failure: Error {}
        let content = UNMutableNotificationContent()
        let old = UNNotificationRequest(identifier: "old", content: content, trigger: nil)
        let new = UNNotificationRequest(identifier: "new", content: content, trigger: nil)
        let action = await Task { () -> [String] in
            var actions = [String]()
            do {
                try await UserNotificationsUpcomingDueCenter.install(new, displacing: old) { request in
                    actions.append("add " + request.identifier)
                    if request.identifier == "new" { throw Failure() }
                } remove: {
                    actions.append("remove " + $0)
                }
                Issue.record("A rejected request must report the failure.")
            } catch is Failure {
                return actions
            } catch {
                Issue.record(error)
            }
            return actions
        }.value
        #expect(action == ["remove old", "add new", "add old"])
    }
}
