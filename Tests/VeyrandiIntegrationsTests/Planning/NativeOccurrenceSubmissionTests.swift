import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeOccurrenceSubmissionTests {
    private func rule(_ fixture: NativePlanningSubmissionFixture) async throws -> NativeOccurrence {
        let read = try #require(fixture.session.financialRead)
        let unit = try #require(read.ledger.units.first)
        let input = try NativeRepeatingPaymentInput(
            spaceID: fixture.session.spaceID, name: "Rent", amount: Money("100", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.session.spaceID, id: unit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: fixture.day.day), missingDay: .lastValidDay, start: fixture.day,
            timeZoneIdentifier: "UTC")
        let prepared = try NativeOccurrenceCommands.save(input, read: read, stamp: stamp(fixture, offset: 1))
        #expect(await NativeOccurrenceSubmission(ledger: fixture.session).submit(prepared, at: instant(fixture, 1)))
        return try #require(try current(fixture))
    }

    private func instant(_ fixture: NativePlanningSubmissionFixture, _ offset: Int) -> Date {
        fixture.instant.addingTimeInterval(TimeInterval(offset * 60))
    }

    private func stamp(_ fixture: NativePlanningSubmissionFixture, offset: Int) -> NativeOccurrenceStamp {
        .init(operationID: UUID(), deviceID: fixture.device, instant: instant(fixture, offset))
    }

    private func current(_ fixture: NativePlanningSubmissionFixture) throws -> NativeOccurrence? {
        try NativeOccurrenceAgenda.occurrences(
            in: #require(fixture.session.book), window: .init(start: fixture.day, end: fixture.day),
            asOf: fixture.day
        ).first
    }

    @Test func saveFailureKeepsThePaymentAndRetryAppliesTheRecordOnce() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let occurrence = try await rule(fixture)
        let read = try #require(fixture.session.financialRead)
        let prepared = try NativeOccurrenceCommands.approve(occurrence, read: read, stamp: stamp(fixture, offset: 2))
        let model = NativeOccurrenceSubmission(ledger: fixture.session)

        fixture.fault.enabled.withLock { $0 = true }
        #expect(await model.submit(prepared, at: instant(fixture, 2)) == false)
        #expect(model.failure == .save)
        #expect(model.pending == prepared)
        #expect(fixture.session.book?.events.isEmpty == true)
        #expect(try current(fixture)?.status == .planned)

        fixture.fault.enabled.withLock { $0 = false }
        #expect(await model.retry(at: instant(fixture, 2)))
        #expect(model.failure == nil)
        #expect(model.pending == nil)
        #expect(fixture.session.book?.events.count == 1)
        #expect(try current(fixture)?.status == .approved)
        // A second tap after the save has nothing to do and adds no record.
        #expect(await model.retry(at: instant(fixture, 3)) == false)
        let stored = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(stored.ledger.events.count == 1)
    }

    @Test func abandonAfterAFailureDiscardsTheChangeAndTheSheetShowsCurrentValues() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let occurrence = try await rule(fixture)
        let read = try #require(fixture.session.financialRead)
        let prepared = try NativeOccurrenceCommands.skip(occurrence, read: read, stamp: stamp(fixture, offset: 2))
        let model = NativeOccurrenceSubmission(ledger: fixture.session)
        fixture.fault.enabled.withLock { $0 = true }
        #expect(await model.submit(prepared, at: instant(fixture, 2)) == false)
        #expect(await model.abandon())
        #expect(model.pending == nil)
        #expect(model.failure == nil)
        fixture.fault.enabled.withLock { $0 = false }
        await fixture.session.load()
        #expect(try current(fixture)?.status == .planned)
    }

    @Test func clearingAFailedCommandAllowsANewOneFromChangedValues() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let occurrence = try await rule(fixture)
        let read = try #require(fixture.session.financialRead)
        let first = try NativeOccurrenceCommands.record(
            occurrence, amount: Money("40", currency: occurrence.amount.currency), on: occurrence.dueDate, read: read,
            stamp: stamp(fixture, offset: 2))
        let model = NativeOccurrenceSubmission(ledger: fixture.session)
        fixture.fault.enabled.withLock { $0 = true }
        #expect(await model.submit(first, at: instant(fixture, 2)) == false)
        #expect(await model.clear() == .cleared)
        fixture.fault.enabled.withLock { $0 = false }
        await fixture.session.load()

        let fresh = try #require(fixture.session.financialRead)
        let changed = try NativeOccurrenceCommands.record(
            try #require(try current(fixture)), amount: Money("60", currency: occurrence.amount.currency),
            on: occurrence.dueDate, read: fresh, stamp: stamp(fixture, offset: 3))
        #expect(await model.submit(changed, at: instant(fixture, 3)))
        let stored = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(stored.ledger.events.count == 1)
        #expect(stored.ledger.events.first?.components.first?.amount.amount == (try ExactDecimal("60")))
    }

    @Test func aCommandThatTheStoreNeverKeptCanBeCleared() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let occurrence = try await rule(fixture)
        let read = try #require(fixture.session.financialRead)
        let stale = try NativeOccurrenceCommands.skip(occurrence, read: read, stamp: stamp(fixture, offset: 2))
        let other = try NativeOccurrenceCommands.approve(occurrence, read: read, stamp: stamp(fixture, offset: 3))
        #expect(
            await fixture.session.commit(other.command, expectedBasis: other.expectedBasis, at: instant(fixture, 3)))

        let model = NativeOccurrenceSubmission(ledger: fixture.session)
        #expect(await model.submit(stale, at: instant(fixture, 4)) == false)
        #expect(model.failure == .conflict)
        #expect(await model.clear() == .cleared)
        #expect(model.pending == nil)
        #expect(model.failure == nil)
    }

    @Test(arguments: ["ru_RU", "en_US", "de_DE"])
    func aPrefilledAmountParsesInItsLocale(_ identifier: String) throws {
        let money = try Money("1234.5", currency: .eur)
        let locale = Locale(identifier: identifier)
        let text = LocalizedMoneyInput.text(money, locale: locale)
        #expect(try LocalizedMoneyInput.parse(text, currency: .eur, locale: locale) == money)
    }

    @Test func undoReturnsAfterSkipAndClearsAfterAnotherChange() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let occurrence = try await rule(fixture)
        let model = NativeOccurrenceSubmission(ledger: fixture.session)
        let read = try #require(fixture.session.financialRead)
        #expect(
            await model.submit(
                try NativeOccurrenceCommands.skip(occurrence, read: read, stamp: stamp(fixture, offset: 2)),
                at: instant(fixture, 2)))
        #expect(try current(fixture)?.status == .skipped)
        let undo = try #require(model.undo)
        let after = try #require(fixture.session.financialRead)
        #expect(
            await model.submit(
                try NativeOccurrenceCommands.undo(undo, read: after, stamp: stamp(fixture, offset: 3)),
                at: instant(fixture, 3)))
        #expect(try current(fixture)?.status == .planned)
        #expect(model.undo == nil)
    }
}
