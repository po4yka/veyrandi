import Foundation
import Testing
import UserNotifications
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

struct NativeLifeTimeReminderTests {
    private typealias Center = UserNotificationsLifeTimeReminderCenter
    private let zone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
    private let monday = SystemSurfaceLifeTimeSource.Schedule(weekday: 2, hour: 9, minute: 30)

    private func instant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private func values() throws -> SystemSurfaceLifeTime {
        try SystemSurfaceLifeTime(
            days: 10_000, counted: FinancialDate(year: 2026, month: 12, day: 2),
            total: .init(
                unit: .hours, number: Decimal(string: "12.5") ?? 0,
                period: FinancialDateRange(
                    start: FinancialDate(year: 2026, month: 12, day: 1),
                    end: FinancialDate(year: 2026, month: 12, day: 31)),
                asOf: FinancialDate(year: 2026, month: 12, day: 2)))
    }

    private func requests(_ values: SystemSurfaceLifeTime, locale: String = "en") -> [UNNotificationRequest] {
        Center.requests(
            values, at: Center.deliveries(monday, timeZone: zone, after: instant(2026, 12, 2)),
            locale: Locale(identifier: locale), timeZone: zone, prefix: Center.prefix(namespace: nil))
    }

    @Test func aWeeklyScheduleHasFourDeliveriesOneWeekApart() throws {
        let dates = Center.deliveries(monday, timeZone: zone, after: instant(2026, 12, 2))
        #expect(dates.count == 4)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let first = calendar.dateComponents([.year, .month, .day, .weekday, .hour, .minute], from: dates[0])
        #expect([first.year, first.month, first.day] == [2026, 12, 7])
        #expect([first.weekday, first.hour, first.minute] == [2, 9, 30])
        let second = calendar.dateComponents([.year, .month, .day, .weekday], from: dates[1])
        #expect([second.year, second.month, second.day, second.weekday] == [2026, 12, 14, 2])
        let triggers = requests(try values()).compactMap { $0.trigger as? UNCalendarNotificationTrigger }
        #expect(triggers.count == 4)
        #expect(triggers.allSatisfy { !$0.repeats })
        #expect(triggers.map(\.dateComponents.day) == [7, 14, 21, 28])
    }

    @Test func eachReminderUsesTheCounterForItsDeliveryDateAndNamesThePeriod() throws {
        let made = requests(try values())
        #expect(made.map(\.identifier).first == "dev.po4yka.veyrandi.life-time.2026-12-07")
        #expect(made[0].content.title == "Life time")
        #expect(made[0].content.body.hasPrefix("Days left: \u{2248}9,995."))
        #expect(made[1].content.body.hasPrefix("Days left: \u{2248}9,988."))
        #expect(made[0].content.body.contains("12.5 h"))
        #expect(made[0].content.body.contains("Dec 1"))
        #expect(made[0].content.body.contains("Dec 31"))
        #expect(made[0].content.body.contains("as of Dec 2"))
        let russian = requests(try values(), locale: "ru")
        #expect(russian[0].content.title == "Время жизни")
        #expect(russian[0].content.body.hasPrefix("Осталось дней: \u{2248}9\u{00A0}995."))
        #expect(russian[0].content.body.contains("12,5 ч"))
        #expect(!russian[0].content.body.contains(".."))
        let noTotal = try SystemSurfaceLifeTime(
            days: 10_000, counted: FinancialDate(year: 2026, month: 12, day: 2), total: nil)
        #expect(requests(noTotal)[0].content.body == "Days left: \u{2248}9,995.")
    }

    @Test func aChangedValueRefreshesTheFutureReminders() throws {
        let before = requests(try values())
        let changed = try SystemSurfaceLifeTime(
            days: 9_000, counted: FinancialDate(year: 2026, month: 12, day: 2), total: nil)
        let after = requests(changed)
        #expect(before.map(\.identifier) == after.map(\.identifier))
        #expect(after[0].content.body == "Days left: \u{2248}8,995.")
        #expect(before[0].content != after[0].content)
    }

    @Test func theReminderCarriesNoProfileInputWithAProfilePresent() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = NativeLongevityStore(
            url: folder.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
            decode: NativeEurostatMortality.release)
        var model = NativeLongevityModel(
            store: store, tables: try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release))
        let saved = model.save(
            LongevityProfile(country: "DE", birthYear: 1985, choice: .female), now: instant(2026, 12, 2), zone: zone)
        #expect(saved == nil)
        #expect(model.outputs(time: nil) == nil)
        model.setReminder(monday)
        let source = try #require(model.outputs(time: nil))
        let published = try #require(
            SystemSurfaceLifeTime.values(
                source, report: nil, period: nil, today: FinancialDate(year: 2026, month: 12, day: 2),
                withheld: false))
        let estimate = try #require(
            try? model.estimate(on: FinancialDate(year: 2026, month: 12, day: 2)).get())
        let markers = [
            "DE", "Germany", "1985", "female", "Female", estimate.table.version, "years",
        ]
        for locale in ["en", "ru"] {
            for request in requests(published, locale: locale) {
                let text =
                    request.content.title + " " + request.content.body + " " + request.identifier
                    + " \(request.content.userInfo)"
                for marker in markers { #expect(!text.contains(marker), "reminder holds \(marker)") }
            }
        }
    }

    @Test func theCenterOwnsOnlyItsPrefixAndTakesAShareOfTheLimit() {
        let space = UUID()
        #expect(Center.prefix(namespace: space).hasPrefix(Center.base))
        #expect(Center.prefix(namespace: nil) == Center.base)
        #expect(NativeNotificationBudget.held([Center.base + "2026-12-07"])[.lifeTime] == 1)
        #expect(NativeNotificationBudget.Center.lifeTime.share == Center.weeks)
    }

    @Test func revokeRemovesOnlyOwnedPendingAndDeliveredReminders() async {
        let namespace = UUID()
        let owned = Center.prefix(namespace: namespace)
        let other = Center.prefix(namespace: UUID())
        let due = "dev.po4yka.veyrandi.due.2026-12-07"
        let list = NativeNotificationListFake(
            pending: [owned + "2026-12-07", owned + "2026-12-14", other + "2026-12-07", due],
            delivered: [owned + "2026-11-30", other + "2026-11-30", due])
        await Center(isolatedTestNamespace: namespace, list: list).revoke()
        #expect(list.pending == [other + "2026-12-07", due])
        #expect(list.delivered == [other + "2026-11-30", due])
    }
}
