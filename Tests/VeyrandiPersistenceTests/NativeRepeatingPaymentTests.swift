import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRepeatingPaymentTests {
    private final class Harness {
        let fixture: NativeLedgerFixture
        let folder: URL
        let url: URL
        var repository: SwiftDataLedgerRepository
        var clock: Date

        init() async throws {
            fixture = try NativeLedgerFixture()
            folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            url = folder.appending(path: "repeating.sqlite")
            repository = try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
            clock = fixture.instant
            _ = try await repository.commit(
                fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: clock)
        }
        deinit { try? FileManager.default.removeItem(at: folder) }

        func read() async throws -> FinancialEngineRead { try await repository.read(spaceID: fixture.space) }

        func stamp() -> NativeOccurrenceStamp {
            clock = clock.addingTimeInterval(60)
            return .init(operationID: UUID(), deviceID: fixture.device, instant: clock)
        }

        func commit(_ prepared: NativeOccurrencePrepared) async throws {
            _ = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: clock)
        }

        func relaunch() async throws -> FinancialEngineRead {
            repository = try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
            return try await read()
        }

        func rule(
            day: Int = 1, amount: String = "100", missingDay: MissingDayPolicy = .lastValidDay,
            direction: ObligationDirection = .payable
        ) async throws -> EntityID<RepeatingPayment> {
            var input = try NativeRepeatingPaymentInput(
                spaceID: fixture.space, name: "Rent", amount: Money(amount, currency: .eur), isEstimate: false,
                account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
                schedule: .monthly(every: 1, day: day), missingDay: missingDay,
                start: FinancialDate(year: 2026, month: 10, day: 1), timeZoneIdentifier: "UTC")
            input.direction = direction
            let prepared = try NativeOccurrenceCommands.save(input, read: try await read(), stamp: stamp())
            try await commit(prepared)
            return input.id
        }

        func occurrences(
            _ read: FinancialEngineRead, from start: FinancialDate, to end: FinancialDate, asOf: FinancialDate
        ) throws -> [NativeOccurrence] {
            try NativeOccurrenceAgenda.occurrences(
                in: read.ledger, window: .init(start: start, end: end), asOf: asOf)
        }
    }

    private func day(_ month: Int, _ day: Int, year: Int = 2026) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func plannedPaymentHasOneDateAndKeepsItsExactValuesAcrossRelaunch() async throws {
        let harness = try await Harness()
        var input = try NativeRepeatingPaymentInput(
            spaceID: harness.fixture.space, name: "Dentist", amount: Money("80.25", currency: .eur), isEstimate: false,
            account: .init(spaceID: harness.fixture.space, id: harness.fixture.sourceUnit.id), category: nil,
            note: "Crown", schedule: .monthly(every: 1, day: 15), missingDay: .lastValidDay, start: day(10, 15),
            timeZoneIdentifier: "UTC")
        input.repeats = false
        try await harness.commit(
            NativeOccurrenceCommands.save(input, read: try await harness.read(), stamp: harness.stamp()))

        var read = try await harness.relaunch()
        let planned = try harness.occurrences(read, from: day(1, 1), to: day(12, 31, year: 2036), asOf: day(10, 1))
        #expect(planned.map(\.dueDate) == [try day(10, 15)])
        #expect(planned.first?.amount == (try Money("80.25", currency: .eur)))
        let edit = try NativeOccurrenceCommands.editInput(input.id, in: read.ledger)
        #expect(edit.repeats == false)
        #expect(edit.note == "Crown")

        var changed = edit
        changed.amount = try Money("90.50", currency: .eur)
        try await harness.commit(
            NativeOccurrenceCommands.saveThisAndLater(changed, read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        let edited = try harness.occurrences(read, from: day(1, 1), to: day(12, 31, year: 2036), asOf: day(10, 1))
        #expect(edited.map(\.amount) == [try Money("90.50", currency: .eur)])
        #expect(try NativeOccurrenceCommands.editInput(input.id, in: read.ledger).repeats == false)

        let due = try #require(
            harness.occurrences(read, from: day(10, 15), to: day(10, 15), asOf: day(10, 15)).first)
        let before = read.ledger.events.count
        try await harness.commit(
            NativeOccurrenceCommands.approve(due, read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(read.ledger.events.count == before + 1)
        let after = try harness.occurrences(read, from: day(1, 1), to: day(12, 31, year: 2036), asOf: day(10, 15))
        #expect(after.count == 1)
        #expect(after.first?.remaining.isZero == true)
    }

    @Test func monthEndRuleClampsWithoutDriftAndSurvivesRelaunch() async throws {
        let harness = try await Harness()
        _ = try await harness.rule(day: 31)
        let read = try await harness.relaunch()
        let rows = try harness.occurrences(read, from: day(10, 1), to: day(12, 31), asOf: day(10, 1))
        #expect(rows.map(\.dueDate) == [try day(10, 31), try day(11, 30), try day(12, 31)])
        #expect(rows.map(\.clampedFromDay) == [nil, 31, nil])
        #expect(rows.allSatisfy { $0.status == .planned && $0.name == "Rent" })
        #expect(rows.allSatisfy { $0.amount == (try? Money("100", currency: .eur)) })
        #expect(read.ledger.events.isEmpty)
    }

    @Test func skipRuleLeavesOutMonthWithoutTheDay() async throws {
        let harness = try await Harness()
        _ = try await harness.rule(day: 31, missingDay: .skip)
        let read = try await harness.read()
        let rows = try harness.occurrences(read, from: day(10, 1), to: day(12, 31), asOf: day(10, 1))
        #expect(rows.map(\.dueDate) == [try day(10, 31), try day(12, 31)])
    }

    @Test func approveSavesOneRecordOnTheDueDateAndTrashReturnsThePayment() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(10, 1)).first)
        let prepared = try NativeOccurrenceCommands.approve(first, read: start, stamp: harness.stamp())
        try await harness.commit(prepared)
        try await harness.commit(prepared)

        let approved = try await harness.relaunch()
        #expect(approved.ledger.events.count == 1)
        let event = try #require(approved.ledger.events.first)
        #expect(event.dates.financialDate == (try day(10, 1)))
        let balance = try approved.ledger.balance(
            for: .init(spaceID: harness.fixture.space, id: harness.fixture.sourceUnit.id), asOf: day(10, 31))
        #expect(balance.basis == .anchored(try Money("400", currency: .eur)))
        let row = try #require(
            try harness.occurrences(approved, from: day(10, 1), to: day(10, 31), asOf: day(10, 2)).first)
        #expect(row.status == .approved)
        #expect(row.payments.map(\.event) == [event.id])
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.approve(row, read: approved, stamp: harness.stamp())
        }

        let trash = try LedgerCommand(
            identity: .init(
                operationID: UUID(), payloadDigest: "trash",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: harness.fixture.space, id: event.id)),
                        revision: event.metadata.revision)
                ]),
            operations: [.trashEvents([event.id])], authorDeviceID: harness.fixture.device)
        _ = harness.stamp()
        _ = try await harness.repository.commit(trash, expectedBasis: approved.basis, at: harness.clock)
        let afterTrash = try await harness.relaunch()
        let returned = try #require(
            try harness.occurrences(afterTrash, from: day(10, 1), to: day(10, 31), asOf: day(10, 1)).first)
        #expect(returned.status == .planned)
        #expect(returned.payments.isEmpty)

        try await harness.commit(
            try NativeOccurrenceCommands.approve(returned, read: afterTrash, stamp: harness.stamp()))
        let again = try await harness.relaunch()
        #expect(again.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.count == 1)
        #expect(
            try harness.occurrences(again, from: day(10, 1), to: day(10, 31), asOf: day(10, 2)).first?.status
                == .approved)
    }

    @Test func skipAndItsUndoLeaveTheNextSlotAlone() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(9, 30)).first)
        let skip = try NativeOccurrenceCommands.skip(first, read: start, stamp: harness.stamp())
        try await harness.commit(skip)

        let skipped = try await harness.relaunch()
        let rows = try harness.occurrences(skipped, from: day(10, 1), to: day(11, 30), asOf: day(9, 30))
        #expect(rows.map(\.status) == [.skipped, .planned])
        #expect(rows.map(\.dueDate) == [try day(10, 1), try day(11, 1)])
        #expect(skipped.ledger.events.isEmpty)

        try await harness.commit(try NativeOccurrenceCommands.undo(skip.undo, read: skipped, stamp: harness.stamp()))
        let undone = try await harness.relaunch()
        #expect(
            try harness.occurrences(undone, from: day(10, 1), to: day(11, 30), asOf: day(9, 30)).map(\.status)
                == [.planned, .planned])
    }

    @Test func postponeMovesOnlyTheDueDateAndTheQueryFollowsIt() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(9, 30)).first)
        let postpone = try NativeOccurrenceCommands.postpone(first, to: day(11, 5), read: start, stamp: harness.stamp())
        try await harness.commit(postpone)

        let moved = try await harness.relaunch()
        #expect(try harness.occurrences(moved, from: day(10, 1), to: day(10, 31), asOf: day(9, 30)).isEmpty)
        let november = try harness.occurrences(moved, from: day(11, 1), to: day(11, 30), asOf: day(9, 30))
        #expect(november.map(\.dueDate) == [try day(11, 1), try day(11, 5)])
        #expect(november[1].slot == (try day(10, 1)))
        #expect(november[1].status == .postponed(from: try day(10, 1)))

        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.postpone(november[1], to: day(11, 5), read: moved, stamp: harness.stamp())
        }
        try await harness.commit(
            try NativeOccurrenceCommands.undo(postpone.undo, read: moved, stamp: harness.stamp()))
        let undone = try await harness.relaunch()
        #expect(
            try harness.occurrences(undone, from: day(10, 1), to: day(10, 31), asOf: day(9, 30)).first?.status
                == .planned)
    }

    @Test func recordEarlyDatesTheRecordTodayAndPartialPaymentKeepsTheRemainder() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(9, 24)).first)
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                first, amount: Money("40", currency: .eur), on: day(9, 24), read: start, stamp: harness.stamp()))

        let partial = try await harness.relaunch()
        #expect(partial.ledger.events.first?.dates.financialDate == (try day(9, 24)))
        let remaining = try #require(
            try harness.occurrences(partial, from: day(10, 1), to: day(10, 31), asOf: day(9, 24)).first)
        #expect(remaining.status == .remaining(try Money("60", currency: .eur)))
        #expect(remaining.dueDate == (try day(10, 1)))
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.record(
                remaining, amount: Money("61", currency: .eur), on: day(9, 24), read: partial, stamp: harness.stamp())
        }
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                remaining, amount: Money("60", currency: .eur), on: day(9, 25), read: partial, stamp: harness.stamp()))
        let paid = try await harness.relaunch()
        let done = try #require(
            try harness.occurrences(paid, from: day(10, 1), to: day(10, 31), asOf: day(9, 25)).first)
        #expect(done.status == .paid)
        #expect(done.payments.count == 2)
        #expect(paid.ledger.events.count == 2)
    }

    @Test func oneRecordCoversSeveralPaymentsWithinItsAmountAndUnlinkReturnsThem() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let setup = try await harness.read()
        let event = try harness.fixture.expense(amount: "150", day: day(10, 3), read: setup)
        _ = try await harness.repository.commit(event.command, expectedBasis: setup.basis, at: harness.clock)

        let read = try await harness.read()
        let rows = try harness.occurrences(read, from: day(10, 1), to: day(11, 30), asOf: day(10, 3))
        #expect(rows.first?.status == .overdue)
        let record = try #require(read.ledger.events.first)
        #expect(
            try NativeOccurrenceAgenda.linkCandidates(for: rows[0], in: read.ledger).map(\.event.id) == [record.id])
        #expect(
            try NativeOccurrenceAgenda.linkCandidates(for: rows[0], in: read.ledger).first?.free
                == (try Money("150", currency: .eur)))
        try await harness.commit(
            try NativeOccurrenceCommands.link(
                rows[0], record: record.id, amount: Money("100", currency: .eur), read: read, stamp: harness.stamp()))

        let linked = try await harness.relaunch()
        let after = try harness.occurrences(linked, from: day(10, 1), to: day(11, 30), asOf: day(10, 3))
        #expect(after[0].status == .paid)
        #expect(linked.ledger.events.count == 1)
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.link(
                after[1], record: record.id, amount: Money("51", currency: .eur), read: linked, stamp: harness.stamp())
        }
        let second = try NativeOccurrenceCommands.link(
            after[1], record: record.id, amount: Money("50", currency: .eur), read: linked, stamp: harness.stamp())
        try await harness.commit(second)
        let both = try await harness.relaunch()
        let bothRows = try harness.occurrences(both, from: day(10, 1), to: day(11, 30), asOf: day(10, 3))
        #expect(bothRows[1].status == .remaining(try Money("50", currency: .eur)))
        #expect(
            try NativeOccurrenceAgenda.payments(of: record.id, in: both.ledger).map(\.occurrence.slot)
                == [try day(10, 1), try day(11, 1)])
        #expect(try NativeOccurrenceAgenda.linkCandidates(for: bothRows[1], in: both.ledger).isEmpty)

        let payment = try #require(bothRows[0].payments.first)
        try await harness.commit(
            try NativeOccurrenceCommands.unlink(payment, of: bothRows[0], read: both, stamp: harness.stamp()))
        try await harness.commit(
            try NativeOccurrenceCommands.undo(second.undo, read: harness.read(), stamp: harness.stamp()))
        let unlinked = try await harness.relaunch()
        #expect(
            try harness.occurrences(unlinked, from: day(10, 1), to: day(11, 30), asOf: day(10, 3)).map(\.status)
                == [.overdue, .planned])
        #expect(unlinked.ledger.events.count == 1)
    }

    @Test func pauseResumeEndAndThisAndLaterEditKeepEarlierPayments() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        let first = try #require(
            try harness.occurrences(read, from: day(10, 1), to: day(10, 31), asOf: day(10, 1)).first)
        try await harness.commit(try NativeOccurrenceCommands.approve(first, read: read, stamp: harness.stamp()))

        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.pause(
                id, from: day(11, 1), through: day(12, 31), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(10, 1), to: day(1, 31, year: 2027), asOf: day(10, 2)).map(\.dueDate)
                == [try day(10, 1), try day(1, 1, year: 2027)])
        #expect(
            try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(11, 2)).first?.state
                == .paused(until: try day(12, 31)))

        try await harness.commit(
            try NativeOccurrenceCommands.resume(id, on: day(12, 1), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(11, 1), to: day(12, 31), asOf: day(12, 1)).map(\.dueDate)
                == [try day(12, 1)])

        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("130", currency: .eur)
        input.start = try day(1, 1, year: 2027)
        try await harness.commit(
            try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        let edited = try harness.occurrences(read, from: day(10, 1), to: day(2, 28, year: 2027), asOf: day(12, 1))
        #expect(edited.first?.status == .approved)
        #expect(edited.first?.amount == (try Money("100", currency: .eur)))
        #expect(edited.last?.amount == (try Money("130", currency: .eur)))
        #expect(read.ledger.events.count == 1)

        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(1, 31, year: 2027), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(1, 1, year: 2027), to: day(3, 31, year: 2027), asOf: day(12, 1))
                .count == 1)
        #expect(
            try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(12, 1)).first?.state
                == .ending(after: try day(1, 31, year: 2027)))
    }

    @Test func stalePreparedCommandIsRejectedAndChangesNothing() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(9, 30)).first)
        let stale = try NativeOccurrenceCommands.skip(first, read: start, stamp: harness.stamp())
        try await harness.commit(
            try NativeOccurrenceCommands.postpone(first, to: day(10, 9), read: start, stamp: harness.stamp()))
        let moved = try await harness.read()
        await #expect(throws: (any Error).self) { try await harness.commit(stale) }
        let after = try await harness.relaunch()
        #expect(after.ledger == moved.ledger)
    }

    @Test func archiveAndRestoreKeepPlansAndTheirPayments() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(10, 1)).first)
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                first, amount: Money("100", currency: .eur), on: day(10, 1), read: start, stamp: harness.stamp()))
        let book = try await harness.read().ledger
        let decoded = try LedgerArchive.decode(try LedgerArchive.encode(book), spaceID: book.spaceID)
        #expect(decoded.planning.repeatingPayments == book.planning.repeatingPayments)

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        let rows = try NativeOccurrenceAgenda.occurrences(
            in: restored, window: .init(start: day(10, 1), end: day(10, 31)), asOf: day(10, 2))
        #expect(rows.first?.status == .paid)
        #expect(rows.first?.payments.first?.event == restored.events.first?.id)
    }

    private func trash(_ event: LedgerEvent, harness: Harness) async throws {
        let read = try await harness.read()
        let command = try LedgerCommand(
            identity: .init(
                operationID: UUID(), payloadDigest: "trash-\(event.id.rawValue)",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: harness.fixture.space, id: event.id)),
                        revision: event.metadata.revision)
                ]),
            operations: [.trashEvents([event.id])], authorDeviceID: harness.fixture.device)
        _ = harness.stamp()
        _ = try await harness.repository.commit(command, expectedBasis: read.basis, at: harness.clock)
    }

    private func correct(_ event: LedgerEvent, to amount: String, harness: Harness) async throws {
        let read = try await harness.read()
        let money = try Money(amount, currency: .eur)
        let old = try #require(event.components.first)
        let component = try EventComponent(id: old.id, metadata: old.metadata, purpose: .expense, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: harness.fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: old.metadata, component: reference, unit: harness.fixture.sourceUnit, amount: money.negated())
        let corrected = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(components: [component], movements: [movement]))
        let command = try LedgerCommand(
            identity: .init(
                operationID: UUID(), payloadDigest: "correct-\(event.id.rawValue)",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: harness.fixture.space, id: event.id)),
                        revision: event.metadata.revision)
                ]),
            operations: [.event(corrected)], authorDeviceID: harness.fixture.device)
        _ = harness.stamp()
        _ = try await harness.repository.commit(command, expectedBasis: read.basis, at: harness.clock)
    }

    private func october(_ harness: Harness, _ read: FinancialEngineRead, asOf: FinancialDate) throws
        -> NativeOccurrence
    {
        try #require(try harness.occurrences(read, from: day(10, 1), to: day(10, 31), asOf: asOf).first)
    }

}

extension NativeRepeatingPaymentTests {
    @Test func aTrashedRecordStopsCountingSoThePaymentCanBeRecordedAgain() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                october(harness, start, asOf: day(10, 1)), amount: Money("100", currency: .eur), on: day(10, 1),
                read: start, stamp: harness.stamp()))
        let paid = try await harness.read()
        try await trash(try #require(paid.ledger.events.first), harness: harness)

        let read = try await harness.relaunch()
        let open = try october(harness, read, asOf: day(10, 1))
        #expect(open.status == .planned)
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                open, amount: Money("100", currency: .eur), on: day(10, 1), read: read, stamp: harness.stamp()))
        let again = try await harness.relaunch()
        #expect(try october(harness, again, asOf: day(10, 1)).status == .paid)
    }

    @Test func aCorrectedRecordLimitsItsLinksTogetherAndTheRemainderCanBeRecorded() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let setup = try await harness.read()
        let expense = try harness.fixture.expense(amount: "100", day: day(10, 3), read: setup)
        _ = try await harness.repository.commit(expense.command, expectedBasis: setup.basis, at: harness.clock)

        for month in [10, 11] {
            let read = try await harness.read()
            let row = try #require(
                try harness.occurrences(read, from: day(month, 1), to: day(month, 28), asOf: day(10, 3)).first)
            try await harness.commit(
                try NativeOccurrenceCommands.link(
                    row, record: expense.event.id, amount: Money("50", currency: .eur), read: read,
                    stamp: harness.stamp()))
        }
        let linked = try await harness.read()
        try await correct(
            try #require(linked.ledger.events.first { $0.id == expense.event.id }), to: "60", harness: harness)

        let read = try await harness.relaunch()
        let rows = try harness.occurrences(read, from: day(10, 1), to: day(11, 30), asOf: day(10, 3))
        #expect(
            rows.map(\.status) == [
                .remaining(try Money("50", currency: .eur)), .remaining(try Money("90", currency: .eur)),
            ])
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                rows[1], amount: Money("90", currency: .eur), on: day(10, 3), read: read, stamp: harness.stamp()))
        let done = try await harness.relaunch()
        #expect(
            try harness.occurrences(done, from: day(11, 1), to: day(11, 30), asOf: day(10, 3)).first?.status == .paid)
    }

    @Test func changeAfterUnlinkSetsTheAmountThatARecordMustCover() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let setup = try await harness.read()
        let expense = try harness.fixture.expense(amount: "100", day: day(10, 1), read: setup)
        _ = try await harness.repository.commit(expense.command, expectedBasis: setup.basis, at: harness.clock)
        var read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.link(
                october(harness, read, asOf: day(10, 1)), record: expense.event.id,
                amount: Money("40", currency: .eur), read: read, stamp: harness.stamp()))
        read = try await harness.read()
        let linked = try october(harness, read, asOf: day(10, 1))
        try await harness.commit(
            try NativeOccurrenceCommands.unlink(
                try #require(linked.payments.first), of: linked, read: read, stamp: harness.stamp()))
        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.change(
                october(harness, read, asOf: day(10, 1)), amount: Money("120", currency: .eur), dueDate: day(10, 1),
                read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        let changed = try october(harness, read, asOf: day(10, 1))
        #expect(changed.amount == (try Money("120", currency: .eur)))
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                changed, amount: Money("120", currency: .eur), on: day(10, 1), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(try october(harness, read, asOf: day(10, 1)).status == .paid)
    }

    @Test func anApprovedRecordTakesNoLink() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.approve(
                october(harness, read, asOf: day(10, 1)), read: read, stamp: harness.stamp()))
        read = try await harness.read()
        let approved = try #require(read.ledger.events.first)
        let november = try #require(
            try harness.occurrences(read, from: day(11, 1), to: day(11, 30), asOf: day(10, 1)).first)
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                november, amount: Money("30", currency: .eur), on: day(10, 1), read: read, stamp: harness.stamp()))
        read = try await harness.read()
        let plan = try #require(read.ledger.planning.repeatingPayments.first { $0.payment.id == id })
        let obligation = try #require(plan.obligations.first)
        let space = harness.fixture.space
        let link = try PaidCoverage(
            metadata: RecordMetadata(spaceID: space, createdAt: harness.clock),
            obligation: .init(spaceID: space, id: obligation.id),
            actualComponent: .init(spaceID: space, id: try #require(approved.components.first).id),
            amounts: .init(
                obligationMoney: Money("10", currency: .eur), actualMoney: Money("10", currency: .eur)))
        let next = try RepeatingPaymentPlan(
            payment: plan.payment, rule: plan.rule, terms: plan.terms, overrides: plan.overrides,
            occurrences: plan.occurrences, obligations: plan.obligations, coverage: plan.coverage + [link])
        let command = try LedgerCommand(
            identity: .init(
                operationID: UUID(), payloadDigest: "link-approved",
                expectedRevisions: [
                    .init(
                        target: .repeatingPayment(.init(spaceID: space, id: plan.payment.id)),
                        revision: plan.payment.metadata.revision)
                ]),
            operations: [.repeatingPayment(next)], authorDeviceID: harness.fixture.device)
        #expect(throws: DomainValidationError.outOfRange("repeating payment record amount")) {
            _ = try read.ledger.applying(command, at: harness.clock)
        }
    }

    @Test func aPartPaidPaymentFinishesInItsCurrencyAfterACurrencyEdit() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        let space = harness.fixture.space
        let unit = try AccountUnit(
            metadata: RecordMetadata(spaceID: space, createdAt: harness.clock),
            account: .init(spaceID: space, id: harness.fixture.source.id), currency: .usd)
        var read = try await harness.read()
        _ = try await harness.repository.commit(
            harness.fixture.command("usd", [.unit(unit)]), expectedBasis: read.basis, at: harness.clock)
        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                october(harness, read, asOf: day(10, 1)), amount: Money("40", currency: .eur), on: day(10, 1),
                read: read, stamp: harness.stamp()))
        read = try await harness.read()
        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("90", currency: .usd)
        input.account = .init(spaceID: space, id: unit.id)
        #expect(throws: DomainValidationError.currencyMismatch) {
            _ = try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp())
        }
        input.start = try day(10, 2)
        try await harness.commit(
            try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp()))

        read = try await harness.relaunch()
        let partly = try october(harness, read, asOf: day(10, 2))
        #expect(partly.status == .remaining(try Money("60", currency: .eur)))
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                partly, amount: Money("60", currency: .eur), on: day(10, 2), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(try october(harness, read, asOf: day(10, 2)).status == .paid)
    }

    @Test func changeRejectsAnotherCurrency() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let read = try await harness.read()
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.change(
                october(harness, read, asOf: day(10, 1)), amount: Money("10", currency: .usd), dueDate: day(10, 1),
                read: read, stamp: harness.stamp())
        }
    }

    @Test func thisAndLaterKeepsAnActivePause() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.pause(id, from: day(10, 1), through: nil, read: read, stamp: harness.stamp()))
        read = try await harness.read()
        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("130", currency: .eur)
        input.start = try day(11, 5)
        try await harness.commit(
            try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp()))

        read = try await harness.relaunch()
        #expect(try harness.occurrences(read, from: day(10, 1), to: day(3, 31, year: 2027), asOf: day(11, 5)).isEmpty)
        #expect(
            try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(11, 5)).first?.state
                == .pausedSince(try day(10, 1)))
    }

    @Test func pauseResumeAndEndReachTermsBeforeALaterEdit() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("130", currency: .eur)
        input.start = try day(12, 1)
        try await harness.commit(
            try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp()))

        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.pause(id, from: day(10, 15), through: nil, read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(10, 20)).first?.state
                == .pausedSince(try day(10, 15)))
        #expect(try harness.occurrences(read, from: day(11, 1), to: day(1, 31, year: 2027), asOf: day(10, 20)).isEmpty)

        try await harness.commit(
            try NativeOccurrenceCommands.resume(id, on: day(10, 20), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(11, 1), to: day(12, 31), asOf: day(10, 20)).map(\.amount)
                == [try Money("100", currency: .eur), try Money("130", currency: .eur)])

        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(11, 15), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(11, 1), to: day(3, 31, year: 2027), asOf: day(10, 20)).map(
                \.dueDate)
                == [try day(11, 1)])
    }

    @Test func endBeforeALaterEditMakesNoPaymentAfterTheLastDay() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("130", currency: .eur)
        input.start = try day(12, 1)
        try await harness.commit(
            try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp()))
        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(11, 15), read: read, stamp: harness.stamp()))

        read = try await harness.relaunch()
        let row = try #require(try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(10, 20)).first)
        #expect(row.state == .ending(after: try day(11, 15)))
        #expect(row.current.amount == (try Money("100", currency: .eur)))
        #expect(try NativeOccurrenceCommands.editInput(id, in: read.ledger).amount == row.current.amount)
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.resume(id, on: day(10, 20), read: read, stamp: harness.stamp())
        }
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOccurrenceCommands.end(id, after: day(3, 31, year: 2027), read: read, stamp: harness.stamp())
        }
        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(11, 20), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: day(10, 20)).first?.state
                == .ending(after: try day(11, 20)))
        #expect(
            try harness.occurrences(read, from: day(11, 1), to: day(3, 31, year: 2027), asOf: day(10, 20)).map(
                \.dueDate)
                == [try day(11, 1)])
    }

    @Test func aLaterEndBringsBackThePaymentsUpToIt() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        var read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(12, 31), read: read, stamp: harness.stamp()))
        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.end(id, after: day(3, 31, year: 2027), read: read, stamp: harness.stamp()))
        read = try await harness.relaunch()
        #expect(
            try harness.occurrences(read, from: day(1, 1, year: 2027), to: day(6, 30, year: 2027), asOf: day(10, 1))
                .map(\.dueDate)
                == [try day(1, 1, year: 2027), try day(2, 1, year: 2027), try day(3, 1, year: 2027)])
    }

    @Test func aTrashedLinkStillBlocksACurrencyEditFromItsPayment() async throws {
        let harness = try await Harness()
        let id = try await harness.rule()
        let space = harness.fixture.space
        let unit = try AccountUnit(
            metadata: RecordMetadata(spaceID: space, createdAt: harness.clock),
            account: .init(spaceID: space, id: harness.fixture.source.id), currency: .usd)
        var read = try await harness.read()
        _ = try await harness.repository.commit(
            harness.fixture.command("usd-trash", [.unit(unit)]), expectedBasis: read.basis, at: harness.clock)
        read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.record(
                october(harness, read, asOf: day(10, 1)), amount: Money("40", currency: .eur), on: day(10, 1),
                read: read, stamp: harness.stamp()))
        read = try await harness.read()
        try await trash(try #require(read.ledger.events.first), harness: harness)
        read = try await harness.read()
        var input = try NativeOccurrenceCommands.editInput(id, in: read.ledger)
        input.amount = try Money("90", currency: .usd)
        input.account = .init(spaceID: space, id: unit.id)
        #expect(throws: DomainValidationError.currencyMismatch) {
            _ = try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: harness.stamp())
        }
    }

    @Test func aLinkWithNothingLeftLeavesThePaymentOpen() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let setup = try await harness.read()
        let expense = try harness.fixture.expense(amount: "100", day: day(10, 3), read: setup)
        _ = try await harness.repository.commit(expense.command, expectedBasis: setup.basis, at: harness.clock)
        for (month, amount) in [(10, "60"), (11, "40")] {
            let read = try await harness.read()
            let row = try #require(
                try harness.occurrences(read, from: day(month, 1), to: day(month, 28), asOf: day(10, 3)).first)
            try await harness.commit(
                try NativeOccurrenceCommands.link(
                    row, record: expense.event.id, amount: Money(amount, currency: .eur), read: read,
                    stamp: harness.stamp()))
        }
        let linked = try await harness.read()
        try await correct(
            try #require(linked.ledger.events.first { $0.id == expense.event.id }), to: "60", harness: harness)
        let read = try await harness.relaunch()
        let november = try #require(
            try harness.occurrences(read, from: day(11, 1), to: day(11, 28), asOf: day(11, 5)).first)
        #expect(november.payments.isEmpty)
        #expect(november.status == .overdue)
    }

    @Test func undoOfASkipKeepsAnEarlierChangeToThePayment() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        var read = try await harness.read()
        try await harness.commit(
            try NativeOccurrenceCommands.change(
                october(harness, read, asOf: day(10, 1)), amount: Money("150", currency: .eur), dueDate: day(10, 5),
                read: read, stamp: harness.stamp()))
        read = try await harness.read()
        let skip = try NativeOccurrenceCommands.skip(
            october(harness, read, asOf: day(10, 1)), read: read, stamp: harness.stamp())
        try await harness.commit(skip)
        read = try await harness.read()
        #expect(try october(harness, read, asOf: day(10, 1)).status == .skipped)
        try await harness.commit(try NativeOccurrenceCommands.undo(skip.undo, read: read, stamp: harness.stamp()))

        read = try await harness.relaunch()
        let restored = try october(harness, read, asOf: day(10, 1))
        #expect(restored.amount == (try Money("150", currency: .eur)))
        #expect(restored.dueDate == (try day(10, 5)))
        #expect(restored.isOpen)
    }
}

extension NativeRepeatingPaymentTests {
    @Test func approvedIncomeAddsToTheAccountAndKeepsItsDirectionAcrossRelaunchAndRestore() async throws {
        let harness = try await Harness()
        let id = try await harness.rule(direction: .receivable)
        let start = try await harness.relaunch()
        let first = try #require(
            try harness.occurrences(start, from: day(10, 1), to: day(10, 31), asOf: day(10, 1)).first)
        #expect(first.isIncome)
        var turned = try NativeOccurrenceCommands.editInput(id, in: start.ledger)
        #expect(turned.direction == .receivable)
        turned.direction = .payable
        #expect(throws: DomainValidationError.invalidValue("repeating payment direction")) {
            _ = try NativeOccurrenceCommands.saveThisAndLater(turned, read: start, stamp: harness.stamp())
        }
        try await harness.commit(NativeOccurrenceCommands.approve(first, read: start, stamp: harness.stamp()))

        let approved = try await harness.relaunch()
        let event = try #require(approved.ledger.events.first)
        #expect(event.components.map(\.purpose) == [.income])
        let balance = try approved.ledger.balance(
            for: .init(spaceID: harness.fixture.space, id: harness.fixture.sourceUnit.id), asOf: day(10, 31))
        #expect(balance.basis == .anchored(try Money("600", currency: .eur)))
        let restored = try LedgerRestore.rebuild(approved.ledger, destination: SpaceID()).book
        let row = try #require(
            try NativeOccurrenceAgenda.occurrences(
                in: restored, window: .init(start: day(10, 1), end: day(10, 31)), asOf: day(10, 2)
            ).first)
        #expect(row.isIncome)
        #expect(row.status == .approved)
    }

    @Test func anIncomeLinksOnlyToAnIncomeRecord() async throws {
        let harness = try await Harness()
        _ = try await harness.rule(direction: .receivable)
        let expense = try harness.fixture.expense(amount: "100", day: day(10, 1), read: try await harness.read())
        _ = harness.stamp()
        _ = try await harness.repository.commit(
            expense.command, expectedBasis: try await harness.read().basis, at: harness.clock)
        let start = try await harness.read()
        let rows = try harness.occurrences(start, from: day(10, 1), to: day(11, 30), asOf: day(11, 2))
        #expect(try NativeOccurrenceAgenda.linkCandidates(for: rows[0], in: start.ledger).isEmpty)

        try await harness.commit(
            NativeOccurrenceCommands.record(
                rows[0], amount: Money("40", currency: .eur), on: day(10, 1), read: start, stamp: harness.stamp()))
        let part = try await harness.relaunch()
        let open = try #require(
            try harness.occurrences(part, from: day(10, 1), to: day(10, 31), asOf: day(11, 2)).first)
        #expect(open.status == .remaining(try Money("60", currency: .eur)))
        #expect(part.ledger.planning.repeatingPayments.first?.obligations.map(\.terms.direction) == [.receivable])
    }
}

extension NativeLedgerFixture {
    fileprivate func expense(
        amount: String, day: FinancialDate, read: FinancialEngineRead
    ) throws -> (command: LedgerCommand, event: LedgerEvent) {
        let money = try Money(amount, currency: .eur)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: sourceUnit, amount: money.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        return (try command("expense-\(event.id.rawValue)", [.event(event)]), event)
    }
}
