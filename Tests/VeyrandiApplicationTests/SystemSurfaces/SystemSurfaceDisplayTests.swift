import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceDisplayTests {
    private func snapshot(_ state: SystemSurfaceSnapshot.State, hidden: Bool = false) throws -> SystemSurfaceSnapshot {
        .init(
            generatedAt: Date(timeIntervalSince1970: 0), day: try .init(year: 2026, month: 9, day: 24),
            timeZoneID: "GMT", localeIdentifier: "en", amountsHidden: hidden, state: state)
    }

    @Test func aWidgetShowsItsContentUnlessTheAppLockOrHiddenModeApplies() throws {
        #expect(SystemSurfaceDisplay.disclosure(try snapshot(.unavailable(.noSpace))) == .shown)
        #expect(SystemSurfaceDisplay.disclosure(try snapshot(.unavailable(.noSpace), hidden: true)) == .hidden)
        // The app lock takes priority over hidden mode.
        #expect(SystemSurfaceDisplay.disclosure(try snapshot(.locked)) == .locked)
        #expect(SystemSurfaceDisplay.disclosure(try snapshot(.locked, hidden: true)) == .locked)
    }

    /// The host removes the snapshot and requests a reload of the widget timelines when this rule is true.
    @Test func theSnapshotIsRevokedWhenHiddenModeComesOnOrTheAppLockIsOn() {
        #expect(SystemSurfaceDisplay.revokesSnapshot(appLocked: false, wasHidden: false, isHidden: true))
        #expect(SystemSurfaceDisplay.revokesSnapshot(appLocked: true, wasHidden: false, isHidden: false))
        #expect(SystemSurfaceDisplay.revokesSnapshot(appLocked: true, wasHidden: true, isHidden: true))
        // Hidden mode that stays on, goes off, or stays off keeps the snapshot; the next publication replaces it.
        #expect(!SystemSurfaceDisplay.revokesSnapshot(appLocked: false, wasHidden: true, isHidden: true))
        #expect(!SystemSurfaceDisplay.revokesSnapshot(appLocked: false, wasHidden: true, isHidden: false))
        #expect(!SystemSurfaceDisplay.revokesSnapshot(appLocked: false, wasHidden: false, isHidden: false))
    }

    @Test func snapshotIsStaleOnlyAfterItsDay() throws {
        let value = try snapshot(.locked)
        #expect(!SystemSurfaceDisplay.isStale(value, on: try .init(year: 2026, month: 9, day: 24)))
        #expect(!SystemSurfaceDisplay.isStale(value, on: try .init(year: 2026, month: 9, day: 23)))
        #expect(SystemSurfaceDisplay.isStale(value, on: try .init(year: 2026, month: 9, day: 25)))
    }

    @Test func daysLeftAndTripPhaseCountWholeDays() throws {
        let september = try FinancialDateRange(
            start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30))
        #expect(SystemSurfaceDisplay.daysLeft(in: september, on: try .init(year: 2026, month: 9, day: 24)) == 6)
        #expect(SystemSurfaceDisplay.daysLeft(in: september, on: try .init(year: 2026, month: 10, day: 2)) == 0)
        let trip = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 3), end: .init(year: 2026, month: 10, day: 9))
        #expect(
            SystemSurfaceDisplay.tripPhase(trip, on: try .init(year: 2026, month: 9, day: 24))
                == .upcoming(daysToStart: 9))
        #expect(
            SystemSurfaceDisplay.tripPhase(trip, on: try .init(year: 2026, month: 10, day: 5))
                == .inProgress(day: 3, dayCount: 7))
        #expect(SystemSurfaceDisplay.tripPhase(trip, on: try .init(year: 2026, month: 10, day: 10)) == .ended)
    }

    @Test func financialDayUsesTheGivenZone() throws {
        // 2026-09-24 23:30 UTC is already 25 September in Tbilisi (UTC+4).
        let instant = Date(timeIntervalSince1970: 1_790_292_600)
        let gmt = try #require(TimeZone(identifier: "GMT"))
        let tbilisi = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        #expect(SystemSurfaceDisplay.financialDay(instant, timeZone: gmt) == (try .init(year: 2026, month: 9, day: 24)))
        #expect(
            SystemSurfaceDisplay.financialDay(instant, timeZone: tbilisi) == (try .init(year: 2026, month: 9, day: 25)))
    }

    @Test func upcomingItemsStayInsideTheHorizonAndTheWeek() throws {
        let days = [23, 24, 27, 28, 30].map { try? FinancialDate(year: 2026, month: 9, day: $0) }.compactMap { $0 }
        let items = days.map {
            SystemSurfaceUpcoming.Item(
                id: "recorded:\($0.day)", date: $0, title: "Item \($0.day)", amount: nil, kind: .recorded,
                eventID: nil, subscriptionID: nil, accountName: nil)
        }
        let upcoming = SystemSurfaceUpcoming(
            horizonEnd: try .init(year: 2026, month: 9, day: 28), total: nil, items: items)
        let thursday = try FinancialDate(year: 2026, month: 9, day: 24)
        #expect(SystemSurfaceDisplay.items(upcoming, on: thursday).map(\.date.day) == [24, 27, 28])
        // A Monday week holds 21 to 27 September; a Sunday week holds 20 to 26 September.
        #expect(
            SystemSurfaceDisplay.itemsThisWeek(upcoming, on: thursday, firstWeekday: 2).map(\.date.day) == [24, 27])
        #expect(SystemSurfaceDisplay.itemsThisWeek(upcoming, on: thursday, firstWeekday: 1).map(\.date.day) == [24])
    }
}
