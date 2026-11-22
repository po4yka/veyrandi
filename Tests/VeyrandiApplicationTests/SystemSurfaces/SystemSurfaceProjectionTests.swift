import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The trip Live Activity and upcoming-due reminders project the snapshot content for privacy.
struct SystemSurfaceProjectionTests {
    private let space = UUID()
    private let event = UUID()
    private let subscription = UUID()

    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try .init(year: 2026, month: month, day: day)
    }

    private func content() throws -> SystemSurfaceContent {
        let eur = { (value: String) in SystemSurfaceAmount(try Money(value, currency: .eur)) }
        let items = [
            SystemSurfaceUpcoming.Item(
                id: "recorded:\(event.uuidString)", date: try day(9, 25), title: "Rent", amount: try eur("700"),
                kind: .recorded, eventID: event, subscriptionID: nil, accountName: "Bank"),
            SystemSurfaceUpcoming.Item(
                id: "subscription:\(subscription.uuidString):FinancialDate(year: 2026, month: 9, day: 28)",
                date: try day(9, 28), title: "Music", amount: try eur("9.99"), kind: .subscription, eventID: nil,
                subscriptionID: subscription, accountName: nil),
            SystemSurfaceUpcoming.Item(
                id: "recorded:past", date: try day(9, 24), title: "Today", amount: nil, kind: .recorded,
                eventID: nil, subscriptionID: nil, accountName: nil),
        ]
        return .init(
            spaceID: space, spaceName: "Home", reportingCurrency: "EUR", cashFlow: nil, budgets: [],
            accounts: nil, upcoming: .init(horizonEnd: try day(10, 7), total: nil, items: items), netWorth: nil,
            trips: [
                .init(
                    tripID: UUID(), name: "Tbilisi trip", dates: try .init(start: day(10, 3), end: day(10, 9)),
                    currency: "EUR", planned: try eur("900"), spent: try eur("120"))
            ],
            subscriptions: .init(activeCount: 1, monthlyCost: nil))
    }

    private func activity(
        on date: FinancialDate, hidden: Bool = false, locked: Bool = false,
        output: SystemSurfaceLockScreenOutput = .namesAndAmounts
    ) throws -> SystemSurfaceTripActivityContent? {
        SystemSurfaceTripActivity.content(
            try content(), day: date, now: Date(timeIntervalSince1970: 5), amountsHidden: hidden, appLocked: locked,
            lockScreenOutput: output)
    }

    @Test func liveActivityShowsTheTripOnlyWhilePermitted() throws {
        #expect(try activity(on: day(10, 2)) == nil)
        #expect(try activity(on: day(10, 10)) == nil)
        let shown = try #require(try activity(on: day(10, 5)))
        #expect(shown.disclosure == .shown)
        #expect(shown.name == "Tbilisi trip")
        #expect((shown.day, shown.dayCount) == (3, 7))
        #expect(shown.spent?.money == (try Money("120", currency: .eur)))
        #expect(shown.planned?.money == (try Money("900", currency: .eur)))
        for (value, disclosure) in [
            (try activity(on: day(10, 5), output: .generic), SystemSurfaceTripActivityContent.Disclosure.generic),
            (try activity(on: day(10, 5), hidden: true), .hidden),
            (try activity(on: day(10, 5), hidden: true, locked: true), .generic),
        ] {
            let projected = try #require(value)
            #expect(projected.disclosure == disclosure)
            #expect(projected.name == nil && projected.spent == nil && projected.planned == nil)
            #expect((projected.day, projected.dayCount) == (3, 7))
            // The mask needs the trip currency even when every amount is removed.
            #expect(projected.currency == "EUR")
        }
    }

    @Test func retainedActivityPayloadRequiresTheMatchingCurrentSnapshot() throws {
        let book = try content()
        let tripID = try #require(book.trip?.tripID)
        let today = try day(10, 5)
        let now = Date(timeIntervalSince1970: 5)
        let shown = try #require(SystemSurfaceTripActivity.content(
            book, day: today, now: now, amountsHidden: false, appLocked: false, lockScreenOutput: .namesAndAmounts))
        let payload = SystemSurfaceTripActivity.payload(shown)
        #expect(payload.name == nil && payload.spent == nil && payload.planned == nil)
        let snapshot = SystemSurfaceSnapshot(
            generatedAt: now, day: today, timeZoneID: "UTC", localeIdentifier: "en_US",
            amountsHidden: false, lockScreenOutput: .namesAndAmounts, state: .ready(book))
        #expect(SystemSurfaceTripActivity.display(payload, snapshot: snapshot, spaceID: space, tripID: tripID).name == shown.name)
        #expect(SystemSurfaceTripActivity.display(shown, snapshot: nil, spaceID: space, tripID: tripID).name == nil)
        #expect(SystemSurfaceTripActivity.display(payload, snapshot: snapshot, spaceID: space, tripID: UUID()).name == nil)
    }

    @Test func remindersFireTheDayBeforeWithTheirDisclosure() throws {
        let today = try day(9, 24)
        let shown = SystemSurfaceDueReminder.reminders(
            try content(), day: today, amountsHidden: false, appLocked: false, showAmounts: true)
        #expect(shown.map(\.dueDate) == [try day(9, 25), try day(9, 28)])
        #expect(shown.map(\.fireDay) == [try day(9, 24), try day(9, 25)])
        #expect(
            shown.first?.disclosure
                == .shown(title: "Rent", amount: .init(try Money("700", currency: .eur)), accountName: "Bank"))
        #expect(
            shown.map(\.link) == [
                .record(spaceID: space, eventID: event),
                .subscription(spaceID: space, subscriptionID: subscription),
            ])
        let hidden = SystemSurfaceDueReminder.reminders(
            try content(), day: today, amountsHidden: true, appLocked: false, showAmounts: true)
        #expect(hidden.first?.disclosure == .hidden(title: "Rent", accountName: "Bank"))
        for (locked, amounts) in [(false, false), (true, true)] {
            let generic = SystemSurfaceDueReminder.reminders(
                try content(), day: today, amountsHidden: false, appLocked: locked, showAmounts: amounts)
            #expect(generic.map(\.disclosure) == [.generic, .generic])
        }
        #expect(
            SystemSurfaceDueReminder.reminders(
                nil, day: today, amountsHidden: false, appLocked: false, showAmounts: true
            ).isEmpty)
    }

    @Test func theLeadTimeAndTheHourMoveOnlyUpcomingPayments() throws {
        let today = try day(9, 22)
        let plan = SystemSurfaceDueReminder.Plan(leadDays: 3, hour: 18)
        let due = SystemSurfaceDueReminder.reminders(
            try content(), day: today, amountsHidden: false, appLocked: false, showAmounts: false, plan: plan)
        // The payment that is due on 24 September has its lead day in the past, so it fires today, two days ahead.
        #expect(due.map(\.fireDay) == [try day(9, 22), try day(9, 22), try day(9, 25)])
        #expect(due.map(\.leadDays) == [3, 2, 3])
        #expect(due.allSatisfy { $0.fireHour == 18 })
    }

    @Test func eachKindHasItsOwnSwitch() throws {
        let today = try day(9, 20)
        func ids(_ plan: SystemSurfaceDueReminder.Plan) throws -> [UUID?] {
            SystemSurfaceDueReminder.reminders(
                try content(), day: today, amountsHidden: false, appLocked: false, showAmounts: false, plan: plan
            ).compactMap { reminder in
                switch reminder.link {
                case .record(_, let id), .subscription(_, let id): id
                default: nil
                }
            }
        }
        #expect(try ids(.init(upcoming: true, renewals: false)) == [event])
        #expect(try ids(.init(upcoming: false, renewals: true)) == [subscription])
        #expect(try ids(.init(upcoming: false, renewals: false)).isEmpty)
    }

    @Test func monthlyReviewFiresOnTheFirstDayWithNoFinancialText() throws {
        let plan = SystemSurfaceDueReminder.Plan(upcoming: false, renewals: false, monthlyReview: true, hour: 8)
        let due = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 24), amountsHidden: false, appLocked: false, showAmounts: true, plan: plan)
        #expect(due.first?.fireDay == (try day(10, 1)))
        #expect(due.count == 6, "A person away for months still gets the next reviews.")
        #expect(due.last?.fireDay == (try FinancialDate(year: 2027, month: 3, day: 1)))
        #expect(due.first?.disclosure == .monthlyReview)
        #expect(due.first?.fireHour == 8)
        #expect(due.first?.link == .overview(spaceID: space))
        let firstDay = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 1), amountsHidden: false, appLocked: false, showAmounts: true, plan: plan)
        #expect(firstDay.prefix(2).map(\.fireDay) == [try day(9, 1), try day(10, 1)])
    }

    @Test func thePlanFollowsThePersonsChoices() {
        let plan = SystemSurfaceDueReminder.Plan(
            SystemSurfacePreferences(
                upcomingReminders: true, renewalReminders: false, monthlyReview: true, upcomingLeadDays: 2,
                upcomingHour: 12))
        #expect(plan == .init(upcoming: true, renewals: false, monthlyReview: true, leadDays: 2, hour: 12))
        let fresh = SystemSurfaceDueReminder.Plan(SystemSurfacePreferences.fresh)
        #expect(fresh == .init(upcoming: false, renewals: false, monthlyReview: false, leadDays: 1, hour: 9))
    }

    @Test func reminderChoicesSurviveTheStoredFormat() throws {
        let value = SystemSurfacePreferences(
            upcomingReminders: true, renewalReminders: true, monthlyReview: true, upcomingLeadDays: 3, upcomingHour: 18)
        let stored = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(SystemSurfacePreferences.self, from: stored) == value)
    }

    @Test func reminderIdentifiersAreSafeAndStable() throws {
        let first = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 24), amountsHidden: false, appLocked: false, showAmounts: false)
        let second = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 24), amountsHidden: true, appLocked: true, showAmounts: true)
        #expect(first.map(\.id) == second.map(\.id))
        #expect(Set(first.map(\.id)).count == first.count)
        #expect(first.first?.id == "due.recorded.\(event.uuidString)")
        let safe = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-")
        for reminder in first {
            #expect(reminder.id.unicodeScalars.allSatisfy(safe.contains), "\(reminder.id)")
        }
    }
}

extension SystemSurfaceProjectionTests {
    /// Rent is due on 25 September and the renewal on 28 September.
    @Test func aLeadDayThatIsPastMovesToTheNextDayBeforeTheDueDate() throws {
        let plan = SystemSurfaceDueReminder.Plan(leadDays: 3)
        let late = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 24), amountsHidden: false, appLocked: false, showAmounts: false, plan: plan)
        #expect(late.map(\.fireDay) == [try day(9, 24), try day(9, 25)])
        #expect(late.map(\.leadDays) == [1, 3])
        let renewal = SystemSurfaceDueReminder.reminders(
            try content(), day: try day(9, 27), amountsHidden: false, appLocked: false, showAmounts: false, plan: plan)
        #expect(renewal.map(\.fireDay) == [try day(9, 27)])
        #expect(renewal.map(\.leadDays) == [1])
        // On the due date no time before it is left.
        #expect(
            SystemSurfaceDueReminder.reminders(
                try content(), day: try day(9, 28), amountsHidden: false, appLocked: false, showAmounts: false,
                plan: plan
            ).isEmpty)
    }
}
