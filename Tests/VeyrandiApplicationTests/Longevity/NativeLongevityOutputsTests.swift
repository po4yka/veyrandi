import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLongevityOutputsTests {
    static let profileMarkers = [
        "birthYear", "medianYears", "lowYears", "highYears", "country", "choice", "levels", "1990", "AA",
        "combined", "TEST-2023",
    ]

    private let utc = DomainTimeZone.zone(for: "UTC") ?? .gmt
    private let weekly = SystemSurfaceLifeTimeSource.Schedule(weekday: 2, hour: 9, minute: 0)

    private func saved(_ store: NativeLongevityStore = NativeLongevityFixture.store()) throws -> NativeLongevityModel {
        var model = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        let now = NativeLongevityFixture.instant(2026, 9, 24, zone: utc)
        #expect(
            model.save(LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: now, zone: utc) == nil)
        return model
    }

    private func snapshot(_ source: SystemSurfaceLifeTimeSource?, hidden: Bool = false, locked: Bool = false)
        throws -> SystemSurfaceSnapshot
    {
        let input = try SystemSurfaceFixture().input(hidden: hidden, locked: locked)
        return SystemSurfaceSnapshotBuilder.snapshot(input.with(source))
    }

    private func encoded(_ snapshot: SystemSurfaceSnapshot) throws -> String {
        try #require(String(bytes: try SystemSurfaceSnapshotFile.encode(snapshot), encoding: .utf8))
    }

    private func tokens(_ snapshot: SystemSurfaceSnapshot) throws -> Set<String> {
        var found: Set<String> = []
        func visit(_ value: Any) {
            switch value {
            case let object as [String: Any]:
                for (key, item) in object {
                    found.insert(key)
                    visit(item)
                }
            case let array as [Any]: array.forEach(visit)
            default: found.insert("\(value)")
            }
        }
        visit(try JSONSerialization.jsonObject(with: try SystemSurfaceSnapshotFile.encode(snapshot)))
        return found
    }

    private func rate() throws -> NativeLifeTime? {
        NativeLifeTime(settings: .init(payPerHour: try Money("25", currency: .eur)), jobs: [], rates: nil)
    }

    @Test func theWidgetSnapshotCarriesNoProfileInputWithTheOutputOffOrOn() throws {
        var model = try saved()
        #expect(model.outputs(time: try rate()) == nil)
        let off = try snapshot(model.outputs(time: try rate()))
        #expect(off.lifeTime == nil)
        let offTokens = try tokens(off)
        for marker in Self.profileMarkers { #expect(!offTokens.contains(marker), "snapshot holds \(marker)") }

        model.setWidget(true)
        let shown = try snapshot(model.outputs(time: try rate()))
        let values = try #require(shown.lifeTime)
        let count = try #require(model.count)
        #expect(values.days == count.days)
        #expect(values.counted == count.calculated)
        let shownTokens = try tokens(shown)
        #expect(shownTokens.contains("lifeTime"))
        for marker in Self.profileMarkers { #expect(!shownTokens.contains(marker), "snapshot holds \(marker)") }
    }

    @Test func theWidgetShowsTheCounterAndThePeriodTotalForItsDate() throws {
        var model = try saved()
        model.setWidget(true)
        let fixture = try SystemSurfaceFixture()
        let values = try #require(try snapshot(model.outputs(time: try rate())).lifeTime)
        let total = try #require(values.total)
        #expect(total.unit == .hours)
        #expect(total.number == Decimal(string: "4"))
        #expect(total.period == (try FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 30))))
        #expect(total.asOf == (try fixture.today))
        let count = try #require(model.count)
        #expect(values.remaining(on: count.calculated) == count.days)
        let week = try count.calculated.adding(days: 7)
        let before = try count.calculated.adding(days: -3)
        let after = try count.calculated.adding(days: count.days + 5)
        #expect(values.remaining(on: week) == count.days - 7)
        #expect(values.remaining(on: before) == count.days)
        #expect(values.remaining(on: after) == 0)
    }

    @Test func eachSwitchIsIndependent() throws {
        var model = try saved()
        model.setWidget(true)
        var source = try #require(model.outputs(time: nil))
        #expect(source.widget && source.reminder == nil)
        model.setWidget(false)
        model.setReminder(weekly)
        source = try #require(model.outputs(time: nil))
        #expect(!source.widget && source.reminder == weekly)
        let reminderOnly = SystemSurfaceSnapshotBuilder.published(
            try SystemSurfaceFixture().input().with(source))
        #expect(reminderOnly.snapshot.lifeTime == nil)
        #expect(reminderOnly.lifeTime?.days == model.count?.days)
        model.setReminder(nil)
        #expect(model.outputs(time: nil) == nil)
    }

    @Test func hidingTheDayCountInPersonalFactsKeepsEachOutputAcrossARelaunch() throws {
        let store = NativeLongevityFixture.store()
        var model = try saved(store)
        model.setWidget(true)
        model.setShowsCount(false)
        let relaunched = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        #expect(!relaunched.record.showsCount)
        let source = try #require(relaunched.outputs(time: nil))
        #expect(source.widget)
        #expect(source.reminder == nil)
        #expect(try snapshot(source).lifeTime != nil)
    }

    @Test func hiddenAmountsAndTheAppLockPublishNoValue() throws {
        var model = try saved()
        model.setWidget(true)
        model.setReminder(weekly)
        let source = model.outputs(time: try rate())
        let fixture = try SystemSurfaceFixture()
        for (hidden, locked) in [(true, false), (false, true)] {
            let published = SystemSurfaceSnapshotBuilder.published(
                try fixture.input(hidden: hidden, locked: locked).with(source))
            #expect(published.snapshot.lifeTime == nil)
            #expect(published.lifeTime == nil)
            let unavailable = SystemSurfaceSnapshotBuilder.unavailable(
                .noSpace, appLocked: locked, day: try fixture.today, timeZone: .gmt, now: fixture.now,
                localeIdentifier: "en", amountsHidden: hidden, lifeTime: source)
            #expect(unavailable.lifeTime == nil)
            #expect(!(try encoded(unavailable)).contains("lifeTime"))
        }
    }

    @Test func deletingTheProfileTurnsBothOutputsOff() throws {
        let store = NativeLongevityFixture.store()
        var model = try saved(store)
        model.setWidget(true)
        model.setReminder(weekly)
        model.delete()
        #expect(!model.record.widget)
        #expect(model.record.reminder == nil)
        #expect(model.outputs(time: nil) == nil)
        let now = NativeLongevityFixture.instant(2026, 9, 25, zone: utc)
        #expect(
            model.save(LongevityProfile(country: "BB", birthYear: 1980, choice: .combined), now: now, zone: utc) == nil)
        #expect(model.outputs(time: nil) == nil)
        let relaunched = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        #expect(!relaunched.record.widget && relaunched.record.reminder == nil)
    }
}

extension SystemSurfaceSnapshotBuilder.Input {
    fileprivate func with(_ lifeTime: SystemSurfaceLifeTimeSource?) -> Self {
        .init(
            read: read, spaceName: spaceName, currency: currency, overview: overview, today: today,
            firstWeekday: firstWeekday, timeZone: timeZone, now: now, localeIdentifier: localeIdentifier,
            amountsHidden: amountsHidden, appLocked: appLocked, palette: palette, otherSpaces: otherSpaces,
            lifeTime: lifeTime)
    }
}
