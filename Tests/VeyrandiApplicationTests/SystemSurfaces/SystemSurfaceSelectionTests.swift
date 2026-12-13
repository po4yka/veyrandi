import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceSelectionTests {
    private func snapshot(
        _ fixture: SystemSurfaceFixture, trips: [NativeOverviewTrip] = [], hidden: Bool = false,
        locked: Bool = false, others: [SystemSurfaceSnapshotBuilder.OtherSpace] = []
    ) throws -> SystemSurfaceSnapshot {
        let input = try fixture.input(trips: trips, hidden: hidden, locked: locked)
        return SystemSurfaceSnapshotBuilder.snapshot(
            .init(
                read: input.read, spaceName: input.spaceName, currency: input.currency, overview: input.overview,
                today: input.today, firstWeekday: input.firstWeekday, timeZone: input.timeZone, now: input.now,
                localeIdentifier: input.localeIdentifier, amountsHidden: hidden, appLocked: locked,
                palette: .sage, otherSpaces: others))
    }

    @Test func emptySelectionKeepsTheDefaults() throws {
        let fixture = try SystemSurfaceFixture()
        let content = try #require(SystemSurfaceSelection().content(in: snapshot(fixture)))
        #expect(content.spaceID == fixture.space.rawValue)
        #expect(content.budget?.budgetID == fixture.food.budget.id.rawValue)
        #expect(content.cashFlow?.period.start == (try fixture.day(9, 1)))
        #expect(content.accounts?.rows.count == 2)
    }

    @Test func previousPeriodShowsTheMonthBefore() throws {
        let fixture = try SystemSurfaceFixture()
        let selection = SystemSurfaceSelection(period: .previous)
        let flow = try #require(selection.content(in: snapshot(fixture))?.cashFlow)
        #expect(flow.period == (try FinancialDateRange(start: fixture.day(8, 1), end: fixture.day(8, 31))))
        #expect(flow.expense?.money == (try fixture.eur("0")))
        #expect(flow.weeks.allSatisfy { !$0.isCurrent })
    }

    @Test func selectedBudgetBecomesTheShownBudget() throws {
        let fixture = try SystemSurfaceFixture()
        let second = fixture.budgets[2].budget.id.rawValue
        let content = try #require(SystemSurfaceSelection(budgetID: second).content(in: snapshot(fixture)))
        #expect(content.budget?.budgetID == second)
        #expect(content.budget?.remaining?.money == (try fixture.eur("-50.50")))
        #expect(try SystemSurfaceSelection(budgetID: UUID()).content(in: snapshot(fixture)) == nil)
    }

    @Test func selectedAccountsHaveTheirOwnTotal() throws {
        let fixture = try SystemSurfaceFixture()
        let bank = fixture.pace.unit.id.rawValue
        let selection = SystemSurfaceSelection(accountIDs: [bank])
        let accounts = try #require(selection.content(in: snapshot(fixture))?.accounts)
        #expect(accounts.rows.map(\.unitID) == [bank])
        #expect(accounts.total?.money == (try fixture.eur("5899.50")))
        #expect(accounts.missingRates == 0)
        #expect(accounts.ratesDate == nil)
    }

    @Test func aMissingAccountDoesNotSubstituteAnotherAccount() throws {
        let fixture = try SystemSurfaceFixture()
        let value = try snapshot(fixture)
        #expect(SystemSurfaceSelection(accountIDs: [UUID()]).content(in: value) == nil)
        #expect(SystemSurfaceSelection(accountIDs: [fixture.pace.unit.id.rawValue, UUID()]).content(in: value) == nil)
    }

    @Test func selectedAccountWithoutRateIsIncomplete() throws {
        let fixture = try SystemSurfaceFixture()
        let selection = SystemSurfaceSelection(accountIDs: [fixture.pace.dollarUnit.id.rawValue])
        let accounts = try #require(selection.content(in: snapshot(fixture))?.accounts)
        #expect(accounts.total == nil)
        #expect(accounts.missingRates == 1)
    }

    @Test func hiddenSelectionKeepsNoAmountAndStatesNoFalseRateGap() throws {
        let fixture = try SystemSurfaceFixture()
        let selection = SystemSurfaceSelection(accountIDs: [fixture.pace.unit.id.rawValue])
        let accounts = try #require(selection.content(in: snapshot(fixture, hidden: true))?.accounts)
        #expect(accounts.total == nil)
        #expect(accounts.missingRates == 0)
    }

    @Test func hiddenWidgetChoicesAndRowsOmitNamesNotesAndAmountsButKeepTheirDestinations() throws {
        let fixture = try SystemSurfaceFixture()
        let trip = try fixture.trip("Private trip", from: fixture.day(9, 20), to: fixture.day(9, 28))
        let expense = try fixture.event("123", 9, 25, note: "Private note 123")
        let value = SystemSurfaceSnapshotBuilder.snapshot(
            try fixture.input(events: [expense], trips: [trip], hidden: true))
        let original = try #require(value.spaces.first)
        let projected = try #require(value.widgetSpaces.first)
        #expect(original.upcoming.items.first?.title == "Private note 123")
        #expect(original.trip?.name == "Private trip")
        #expect(projected.spaceName != original.spaceName)
        #expect(projected.budget?.name != original.budget?.name)
        #expect(projected.trip?.name != original.trip?.name)
        #expect(projected.trip?.tripID == trip.id)
        let rows = try #require(projected.accounts?.rows)
        #expect(rows.map(\.name) == ["••• 1", "••• 2"])
        let selected = try #require(SystemSurfaceSelection(accountIDs: [rows[1].unitID]).content(in: value))
        #expect(selected.accounts?.rows == [rows[1]])
        #expect(selected.accounts?.total == nil)
        let item = try #require(selected.upcoming.items.first)
        #expect(item.eventID == expense.id.rawValue)
        #expect(item.title == "••• 1" && item.accountName == nil && item.amount == nil)
        #expect(selected.spaceName == projected.spaceName && selected.trip?.name == projected.trip?.name)
    }

    @Test func selectedTripBecomesTheShownTrip() throws {
        let fixture = try SystemSurfaceFixture()
        let now = try fixture.trip("Now", from: fixture.day(9, 20), to: fixture.day(9, 28))
        let later = try fixture.trip("Later", from: fixture.day(10, 3), to: fixture.day(10, 9))
        let ended = try fixture.trip("Ended", from: fixture.day(9, 1), to: fixture.day(9, 2))
        let value = try snapshot(fixture, trips: [later, ended, now])
        #expect(SystemSurfaceSelection().content(in: value)?.trips.map(\.name) == ["Now", "Later"])
        #expect(SystemSurfaceSelection(tripID: later.id).content(in: value)?.trip?.name == "Later")
    }

    @Test func selectedSpaceReadsOnlyItsOwnContent() throws {
        let fixture = try SystemSurfaceFixture()
        let otherFixture = try SystemSurfaceFixture()
        let other = SystemSurfaceSnapshotBuilder.OtherSpace(
            read: try otherFixture.read([try otherFixture.event("7", 9, 5)]), spaceName: "Travel", overview: nil)
        let value = try snapshot(fixture, others: [other])
        let selected = SystemSurfaceSelection(spaceID: otherFixture.space.rawValue)
        #expect(selected.content(in: value)?.spaceName == "Travel")
        #expect(selected.content(in: value)?.cashFlow?.expense?.money == (try fixture.eur("7")))
        #expect(SystemSurfaceSelection(spaceID: UUID()).content(in: value) == nil)
        #expect(try selected.content(in: snapshot(fixture)) == nil)
    }

    @Test func hiddenModeAndTheAppLockReachEverySpace() throws {
        let fixture = try SystemSurfaceFixture()
        let otherFixture = try SystemSurfaceFixture()
        let other = SystemSurfaceSnapshotBuilder.OtherSpace(
            read: try otherFixture.read([try otherFixture.event("7", 9, 5)]), spaceName: "Travel", overview: nil)
        let hidden = try snapshot(fixture, hidden: true, others: [other])
        #expect(hidden.otherSpaces.count == 1)
        #expect(hidden.widgetSpaces.map(\.spaceName) == ["••• 1", "••• 2"])
        let second = SystemSurfaceSelection(spaceID: otherFixture.space.rawValue)
        #expect(second.content(in: hidden)?.spaceName == "••• 2")
        #expect(
            hidden.otherSpaces.allSatisfy {
                $0.cashFlow?.expense == nil && $0.cashFlow?.weeks.allSatisfy { !$0.hasIncome } == true
            })
        let locked = try snapshot(fixture, locked: true, others: [other])
        #expect(locked.otherSpaces.isEmpty)
        #expect(SystemSurfaceSelection(spaceID: otherFixture.space.rawValue).content(in: locked) == nil)
    }

    @Test func snapshotCarriesThePaletteThroughItsFile() throws {
        let fixture = try SystemSurfaceFixture()
        let decoded = try SystemSurfaceSnapshotFile.decode(SystemSurfaceSnapshotFile.encode(snapshot(fixture)))
        #expect(decoded.palette == .sage)
    }

    @Test func tripActivityCarriesThePalette() throws {
        let fixture = try SystemSurfaceFixture()
        let now = try fixture.trip("Now", from: fixture.day(9, 20), to: fixture.day(9, 28))
        let content = try fixture.content(fixture.input(trips: [now]))
        let activity = try SystemSurfaceTripActivity.content(
            content, day: fixture.today, now: fixture.now, palette: .graphite)
        #expect(activity?.palette == .graphite)
    }

    @Test func budgetsCarryTheirEnvelopesWithStatus() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let content = try SystemSurfaceSnapshotBuilder.content(
            .init(
                read: read, spaceName: "Home", currency: .init(reportingCurrency: .eur, facts: []), overview: nil,
                today: fixture.today, firstWeekday: 2, timeZone: .gmt, now: fixture.instant, localeIdentifier: "en",
                amountsHidden: false, appLocked: false))
        let envelopes = try #require(content?.budget?.envelopes)
        #expect(envelopes.map(\.name) == ["Groceries", "Eating out", "Transport"])
        #expect(envelopes.map(\.isOver) == [false, true, false])
        #expect(envelopes.dropFirst().first?.remaining?.money == (try fixture.eur("-48.40")))
    }

    @Test func hiddenEnvelopesKeepOnlyTheirNames() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let content = try SystemSurfaceSnapshotBuilder.content(
            .init(
                read: read, spaceName: "Home", currency: .init(reportingCurrency: .eur, facts: []), overview: nil,
                today: fixture.today, firstWeekday: 2, timeZone: .gmt, now: fixture.instant, localeIdentifier: "en",
                amountsHidden: true, appLocked: false))
        let envelopes = try #require(content?.budget?.envelopes)
        #expect(envelopes.allSatisfy { $0.remaining == nil && $0.isOver == nil })
        #expect(envelopes.first?.name == "Groceries")
    }
}
