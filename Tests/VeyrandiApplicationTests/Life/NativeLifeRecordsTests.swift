import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Jobs, habits, and owned items: exact results from Core, corrections, and refused input")
struct NativeLifeRecordsTests {
    let fixture: NativePurchaseFixture
    var instant: Date { fixture.entry.instant }

    init() throws { fixture = try NativePurchaseFixture() }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic life owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    func trashing(_ event: EntityID<LedgerEvent>, in book: LedgerBook) throws -> LedgerBook {
        let command = try NativeRecordActions.trash(
            [.init(spaceID: book.spaceID, id: event)], book: book, deviceID: fixture.entry.device,
            operationID: UUID(), at: instant)
        return try book.applying(command, at: instant).book
    }

    func clock(_ day: Int, _ hour: Int) -> Date {
        var parts = DateComponents(year: 2026, month: 9, day: day, hour: hour)
        parts.timeZone = TimeZone(identifier: "UTC")
        return Calendar(identifier: .gregorian).date(from: parts) ?? .distantPast
    }

    func hourly(
        _ rate: String = "10.00", overtime: String = "1.5", deduction: String = "0.1", from day: FinancialDate
    ) throws -> NativeJobTerms {
        try .init(
            starts: day,
            definition: .init(
                basis: .hourly(fixture.money(rate)),
                adjustments: .init(
                    overtimeMultiplier: ExactDecimal(overtime), userDeductionRate: ExactDecimal(deduction))))
    }

    func shift(_ day: Int, from start: Int, to end: Int, overtimeHours: Int = 0) throws -> NativeShiftDetails {
        try .init(
            day: fixture.day(9, day), startedAt: clock(day, start), endedAt: clock(day, end),
            overtimeSeconds: ExactDecimal(integer: Int64(overtimeHours * 3600)))
    }

    @Test("Eight paid hours with two at time and a half and a ten percent deduction give 90 gross and 81 net")
    func workEstimateIsExactAndReceiptsStaySeparate() throws {
        let (book, events) = try fixture.book([.init(amount: "70.00", day: try fixture.day(9, 20), purpose: .income)])
        let income = try #require(book.events.first { $0.id == events[0] })
        let start = try fixture.day(9, 1)
        var job = NativeJob(name: "Cafe", currency: .eur, terms: [try hourly(from: start)], createdAt: instant)
        job.shifts = [.init(details: try shift(10, from: 8, to: 16, overtimeHours: 2))]
        var summary = try NativeWorkRecords.summary(job, read: read(book), cutoff: try fixture.day(9, 30))
        #expect(summary.gross == (try fixture.money("90.00")))
        #expect(summary.net == (try fixture.money("81.00")))
        #expect(summary.paidHours == ExactRational(ExactDecimal(integer: 8)))
        #expect(summary.received == (try fixture.money("0")))

        job.receipts = [.init(event: income.id, component: income.components[0].id)]
        summary = try NativeWorkRecords.summary(job, read: read(book), cutoff: try fixture.day(9, 30))
        #expect(summary.received == (try fixture.money("70.00")))
        #expect(summary.net == (try fixture.money("81.00")), "A receipt does not change the estimate.")
    }

    @Test("A linked receipt counts only while it is income and by its financial day")
    func receiptAfterCorrection() throws {
        let day = try fixture.day(10, 14)
        let (book, ids) = try fixture.book([.init(amount: "100", day: day, purpose: .income)])
        let income = try #require(book.events.first { $0.id == ids[0] })
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: fixture.day(10, 1))],
            receipts: [.init(event: income.id, component: income.components[0].id)], createdAt: instant)
        let early = try NativeWorkRecords.summary(job, read: read(book), cutoff: day.adding(days: -1))
        #expect(early.received.isZero && early.missingReceipts == 0)
        #expect(try NativeWorkRecords.summary(job, read: read(book), cutoff: day).received == fixture.money("100"))

        var draft = try NativeEntryDraft.editing(income, book: book)
        draft.kind = .expense
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: fixture.money("100")), read: read(book),
            deviceID: fixture.entry.device, instant: instant)
        let corrected = try book.applying(prepared.command, at: instant).book
        let changed = try NativeWorkRecords.summary(job, read: read(corrected), cutoff: day)
        #expect(changed.received.isZero && changed.missingReceipts == 1)
    }

    @Test("The work comparison takes net pay and paid hours from the shifts of one job in the chosen period")
    func workComparisonUsesOwnShifts() throws {
        let (book, _) = try fixture.book([])
        let start = try fixture.day(9, 1)
        var job = NativeJob(name: "Cafe", currency: .eur, terms: [try hourly(from: start)], createdAt: instant)
        job.shifts = [
            .init(details: try shift(10, from: 8, to: 16)), .init(details: try shift(11, from: 8, to: 16)),
            .init(details: try shift(25, from: 8, to: 16)),
        ]
        let period = try FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 15))
        #expect(
            try NativeWorkComparison.earnings(job: job, period: period, read: read(book))
                == .value(netPay: try fixture.money("144.00"), paidHours: ExactDecimal(integer: 16), shifts: 2))
        let empty = try FinancialDateRange(start: fixture.day(9, 12), end: fixture.day(9, 20))
        #expect(try NativeWorkComparison.earnings(job: job, period: empty, read: read(book)) == .noShifts)
    }

    @Test("The default cost is the first active purchase plan with a price")
    func workComparisonDefaultCost() throws {
        let event = NativePlan(
            name: "Trip", kind: .event, estimate: try fixture.money("900"), createdAt: instant, updatedAt: instant)
        let noPrice = NativePlan(name: "Desk", kind: .purchase, createdAt: instant, updatedAt: instant)
        let laptop = NativePlan(
            name: "Laptop", kind: .purchase, estimate: try fixture.money("1200"), createdAt: instant, updatedAt: instant
        )
        #expect(NativeWorkComparison.defaultCost([event, noPrice, laptop])?.name == "Laptop")
        #expect(NativeWorkComparison.defaultCost([event, noPrice]) == nil)
    }

    @Test("A correction recalculates, retains the replaced values, and keeps receipts")
    func correctionRetainsHistory() throws {
        let (ledger, _) = try fixture.book([])
        let start = try fixture.day(9, 1)
        let link = NativeLifeRecordLink(event: .init(), component: .init())
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(deduction: "0", from: start)], receipts: [link],
            createdAt: instant)
        var book = NativeLifeBook(jobs: [job])
        let original = try shift(10, from: 8, to: 16)
        try book.recordShift(original, jobID: job.id)
        try book.validate()
        let shiftID = try #require(book.jobs[0].shifts.first?.id)
        let corrected = try shift(10, from: 8, to: 12)
        try book.correctShift(shiftID, details: corrected, jobID: job.id, at: instant)
        try book.validate()
        #expect(book.jobs[0].shifts[0].details == corrected)
        #expect(book.jobs[0].shifts[0].corrections == [.init(previous: original, correctedAt: instant)])
        #expect(book.jobs[0].receipts == [link])
        let total = try NativeWorkRecords.summary(book.jobs[0], read: read(ledger), cutoff: try fixture.day(9, 30))
        #expect(total.gross == (try fixture.money("40.00")))

        try book.setShiftRemoved(shiftID, jobID: job.id, at: instant)
        try book.validate()
        let removed = try NativeWorkRecords.summary(book.jobs[0], read: read(ledger), cutoff: try fixture.day(9, 30))
        #expect(removed.gross == (try fixture.money("0")))
        #expect(book.jobs[0].shifts.count == 1, "A removed shift stays with its history.")
    }

    @Test("Overlap, a bad span, and missing terms are refused; adjacent shifts are accepted")
    func shiftProblems() throws {
        let start = try fixture.day(9, 1)
        var job = NativeJob(name: "Cafe", currency: .eur, createdAt: instant)
        let first = try shift(10, from: 8, to: 12)
        #expect(NativeWorkRecords.problem(first, in: job) == .noTerms)
        job.terms = [try hourly(from: start)]
        job.shifts = [.init(details: first)]
        #expect(NativeWorkRecords.problem(try shift(10, from: 11, to: 15), in: job) == .overlap)
        #expect(NativeWorkRecords.problem(try shift(10, from: 12, to: 15), in: job) == nil)
        #expect(NativeWorkRecords.problem(try shift(10, from: 15, to: 15), in: job) == .span)
        #expect(NativeWorkRecords.problem(first, in: job, replacing: job.shifts[0].id) == nil)
        var book = NativeLifeBook(jobs: [job])
        try book.recordShift(try shift(10, from: 11, to: 15), jobID: job.id)
        #expect(throws: DomainValidationError.self) { try book.validate() }
    }

    @Test("New dated terms price later shifts; a change that no shift fits is refused")
    func datedTerms() throws {
        let (ledger, _) = try fixture.book([])
        var job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(deduction: "0", from: try fixture.day(9, 1))],
            createdAt: instant)
        job.shifts = [
            .init(details: try shift(10, from: 8, to: 10)), .init(details: try shift(20, from: 8, to: 10)),
        ]
        var book = NativeLifeBook(jobs: [job])
        try book.saveTerms(try hourly("20.00", deduction: "0", from: try fixture.day(9, 15)), jobID: job.id)
        try book.validate()
        let total = try NativeWorkRecords.summary(book.jobs[0], read: read(ledger), cutoff: try fixture.day(9, 30))
        #expect(total.gross == (try fixture.money("60.00")))

        let piece = try NativeJobTerms(
            starts: try fixture.day(9, 18),
            definition: .init(basis: .piece(fixture.money("3.00"), unitName: "box"), adjustments: .init()))
        try book.saveTerms(piece, jobID: job.id)
        #expect(throws: DomainValidationError.self) { try book.validate() }
    }

    @Test("Hours for a purchase name the terms; fixed pay needs stated reference hours")
    func purchaseHours() throws {
        let day = try fixture.day(9, 10)
        var job = NativeJob(name: "Cafe", currency: .eur, createdAt: instant)
        #expect(try NativeWorkRecords.purchaseHours(for: fixture.money("90.00"), job: job, on: day) == .noTerms)
        let terms = try hourly(from: try fixture.day(9, 1))
        job.terms = [terms]
        let hourlyResult = try NativeWorkRecords.purchaseHours(for: fixture.money("90.00"), job: job, on: day)
        #expect(
            hourlyResult
                == .hours(
                    ExactRational(ExactDecimal(integer: 10)),
                    netPerHour: .init(value: ExactRational(ExactDecimal(integer: 9)), unit: .money(.eur)), terms: terms)
        )
        job.terms = [try hourly(deduction: "1", from: try fixture.day(9, 1))]
        #expect(try NativeWorkRecords.purchaseHours(for: fixture.money("90.00"), job: job, on: day) == .noNetPay)
        var fixed = try NativeJobTerms(
            starts: try fixture.day(9, 1),
            definition: .init(basis: .fixed(fixture.money("1600.00")), adjustments: .init()))
        job.terms = [fixed]
        #expect(
            try NativeWorkRecords.purchaseHours(for: fixture.money("90.00"), job: job, on: day) == .noReferenceHours)
        fixed.referenceHours = ExactDecimal(integer: 160)
        job.terms = [fixed]
        guard
            case .hours(let hours, _, _) = try NativeWorkRecords.purchaseHours(
                for: fixture.money("90.00"), job: job, on: day)
        else { Issue.record("Stated reference hours give hours."); return }
        #expect(hours == ExactRational(ExactDecimal(integer: 9)))
    }

    func habit(baseline: String? = "5.00", pauses: [FinancialDateRange] = []) throws -> NativeHabit {
        .init(
            name: "Coffee out", schedule: .daily(every: 1), starts: try fixture.day(9, 1), currency: .eur,
            baseline: try baseline.map { try fixture.money($0) }, pauses: pauses, createdAt: instant)
    }

    @Test("Three avoided slots at 5 estimate 15; a correction to consumed falls to 10 and breaks the streak")
    func habitCorrection() throws {
        let (ledger, _) = try fixture.book([])
        let value = try habit()
        var book = NativeLifeBook(habits: [value])
        for day in 1...3 {
            try book.setOutcome(.avoided(estimate: nil), slot: try fixture.day(9, day), habitID: value.id)
        }
        try book.validate()
        let cutoff = try fixture.day(9, 3)
        var summary = try NativeHabitRecords.summary(book.habits[0], read: read(ledger), cutoff: cutoff)
        #expect(summary.avoidedCost == (try fixture.money("15.00")))
        #expect(summary.avoided == 3 && summary.currentStreak == 3 && summary.longestStreak == 3)

        try book.setOutcome(.consumed(actual: nil), slot: try fixture.day(9, 2), habitID: value.id)
        try book.validate()
        #expect(book.habits[0].occurrences.count == 3, "A correction replaces the result of the slot.")
        summary = try NativeHabitRecords.summary(book.habits[0], read: read(ledger), cutoff: cutoff)
        #expect(summary.avoidedCost == (try fixture.money("10.00")))
        let five = ExactRational(try fixture.money("5.00").amount)
        #expect(
            summary.avoidedParts?.map(\.date) == [try fixture.day(9, 1), try fixture.day(9, 3)]
                && summary.avoidedParts?.allSatisfy { $0.amount == five && $0.kind == .expense } == true,
            "Each avoided slot keeps its own date for the life-time value.")
        #expect(summary.avoided == 2 && summary.consumed == 1 && summary.unlinkedConsumed == 1)
        #expect(summary.currentStreak == 1 && summary.longestStreak == 1)

        try book.setOutcome(nil, slot: try fixture.day(9, 2), habitID: value.id)
        summary = try NativeHabitRecords.summary(book.habits[0], read: read(ledger), cutoff: cutoff)
        #expect(summary.unknown == 1 && summary.consumed == 0)
    }

    @Test("A paused slot is not listed; unknown slots imply no saving; no baseline leaves the cost unavailable")
    func habitPauseAndMissingBaseline() throws {
        let (ledger, _) = try fixture.book([])
        let pause = try FinancialDateRange(start: try fixture.day(9, 2), end: try fixture.day(9, 3))
        var value = try habit(pauses: [pause])
        let cutoff = try fixture.day(9, 5)
        var summary = try NativeHabitRecords.summary(value, read: read(ledger), cutoff: cutoff)
        #expect(summary.slots == [try fixture.day(9, 5), try fixture.day(9, 4), try fixture.day(9, 1)])
        #expect(summary.unknown == 3)
        #expect(summary.avoidedCost == (try fixture.money("0")))

        value.baseline = nil
        value.occurrences = [.init(slot: try fixture.day(9, 1), outcome: .avoided(estimate: nil))]
        summary = try NativeHabitRecords.summary(value, read: read(ledger), cutoff: cutoff)
        #expect(summary.avoidedCost == nil && summary.slotsWithoutEstimate == 1 && summary.avoidedParts == nil)

        value.occurrences = [
            .init(slot: try fixture.day(9, 1), outcome: .avoided(estimate: try fixture.money("7.50")))
        ]
        summary = try NativeHabitRecords.summary(value, read: read(ledger), cutoff: cutoff)
        #expect(summary.avoidedCost == (try fixture.money("7.50")), "A stated estimate keeps its own basis.")
    }

    @Test("A result on a slot the schedule lost stays stored and does not fail the summary")
    func habitScheduleEdit() throws {
        let (ledger, _) = try fixture.book([])
        var value = try habit()
        value.occurrences = [.init(slot: try fixture.day(9, 2), outcome: .avoided(estimate: nil))]
        value.schedule = .weekly(every: 1, weekdays: [1])
        let summary = try NativeHabitRecords.summary(value, read: read(ledger), cutoff: try fixture.day(9, 30))
        #expect(summary.avoided == 0)
        #expect(value.occurrences.count == 1)
    }

    @Test("A consumed link to a trashed expense counts as not linked; two slots cannot share one expense")
    func habitActualLink() throws {
        let (full, events) = try fixture.book([
            .init(amount: "4.00", day: try fixture.day(9, 1)),
            .init(amount: "4.00", day: try fixture.day(9, 1)),
        ])
        let ledger = try trashing(events[1], in: full)
        var value = try habit()
        value.occurrences = [
            .init(slot: try fixture.day(9, 1), outcome: .consumed(actual: events[0])),
            .init(slot: try fixture.day(9, 2), outcome: .consumed(actual: events[1])),
        ]
        let summary = try NativeHabitRecords.summary(value, read: read(ledger), cutoff: try fixture.day(9, 2))
        #expect(summary.consumed == 2 && summary.unlinkedConsumed == 1)
        value.occurrences[1].outcome = .consumed(actual: events[0])
        #expect(throws: DomainValidationError.self) { try NativeLifeBook(habits: [value]).validate() }
        #expect(
            NativeHabitRecords.actualSources(
                for: value, slot: try fixture.day(9, 3), in: ledger, today: try fixture.day(9, 30)
            ).isEmpty)
    }

    @Test("The last covered day has zero days left; the next day is expired; no terms stay unresolved")
    func warrantyDates() throws {
        let (ledger, _) = try fixture.book([])
        var item = NativeOwnedItem(name: "Kettle", createdAt: instant)
        #expect(try NativeOwnedItems.warrantySummary(item, read: read(ledger), cutoff: try fixture.day(9, 24)) == nil)
        item.warranty = .init(starts: try fixture.day(9, 1), expires: try fixture.day(9, 24), conditions: "Store terms")
        let last = try #require(
            try NativeOwnedItems.warrantySummary(item, read: read(ledger), cutoff: try fixture.day(9, 24)))
        #expect(last.status == .inDateRange && last.daysRemaining == 0)
        let after = try #require(
            try NativeOwnedItems.warrantySummary(item, read: read(ledger), cutoff: try fixture.day(9, 25)))
        #expect(after.status == .expired && after.daysRemaining == nil)
        item.warranty?.expires = nil
        let open = try #require(
            try NativeOwnedItems.warrantySummary(item, read: read(ledger), cutoff: try fixture.day(9, 25)))
        #expect(open.status == .openEnded)
    }

    @Test("A reminder asks for a stated end, is planned from today on, and leaves with an archived item")
    func warrantyReminders() throws {
        var item = NativeOwnedItem(name: "Kettle", createdAt: instant)
        let warranty = NativeWarranty(
            starts: try fixture.day(9, 1), expires: try fixture.day(9, 24), conditions: "Store terms",
            reminderDaysBefore: 14)
        item.warranty = warranty
        var book = NativeLifeBook(ownedItems: [item])
        try book.validate()
        let requests = try NativeOwnedItems.reminderRequests(book, today: try fixture.day(9, 1))
        #expect(requests.map(\.day) == [try fixture.day(9, 10)])
        #expect(requests.map(\.daysLeft) == [14])
        #expect(!requests[0].id.contains("Kettle"))
        #expect(try NativeOwnedItems.reminderRequests(book, today: try fixture.day(9, 11)).isEmpty)
        book.ownedItems[0].archived = true
        #expect(try NativeOwnedItems.reminderRequests(book, today: try fixture.day(9, 1)).isEmpty)
        book.ownedItems[0].warranty?.expires = nil
        #expect(throws: DomainValidationError.self) { try book.validate() }
    }

    @Test("The purchase amount follows the linked record; a trashed record is not proof")
    func ownedPurchase() throws {
        let (full, events) = try fixture.book([
            .init(amount: "60.00", day: try fixture.day(9, 1)),
            .init(amount: "8.00", day: try fixture.day(9, 2)),
        ])
        let ledger = try trashing(events[1], in: full)
        let event = try #require(ledger.events.first { $0.id == events[0] })
        var item = NativeOwnedItem(
            name: "Kettle", purchase: .init(event: event.id, component: event.components[0].id), createdAt: instant)
        #expect(NativeOwnedItems.purchase(item, ledger: ledger)?.amount == (try fixture.money("60.00")))
        let gone = try #require(ledger.events.first { $0.id == events[1] })
        item.purchase = .init(event: gone.id, component: gone.components[0].id)
        #expect(NativeOwnedItems.purchase(item, ledger: ledger) == nil)
        let sources = NativeOwnedItems.purchaseSources(in: ledger, today: try fixture.day(9, 30))
        #expect(sources.map(\.event.id) == [event.id])
    }

    @Test("A restored book moves receipts, habit expenses, and purchases to new identities and drops lost links")
    func restoreMovesLinks() throws {
        let (book, events) = try fixture.book([.init(amount: "60.00", day: try fixture.day(9, 1))])
        let event = try #require(book.events.first { $0.id == events[0] })
        let link = NativeLifeRecordLink(event: event.id, component: event.components[0].id)
        let lost = NativeLifeRecordLink(event: .init(), component: .init())
        let life = NativeLifeBook(
            jobs: [.init(name: "Cafe", currency: .eur, receipts: [link, lost], createdAt: instant)],
            habits: [
                .init(
                    name: "Coffee", schedule: .daily(every: 1), starts: try fixture.day(9, 1), currency: .eur,
                    occurrences: [
                        .init(slot: try fixture.day(9, 1), outcome: .consumed(actual: event.id)),
                        .init(slot: try fixture.day(9, 2), outcome: .consumed(actual: .init())),
                    ],
                    createdAt: instant)
            ],
            ownedItems: [
                .init(name: "Kettle", purchase: link, createdAt: instant),
                .init(name: "Lamp", purchase: lost, createdAt: instant),
            ])
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try life.restoring(from: fixture.space, using: restored)
        let newEvent = try #require(restored.book.events.first)
        let newLink = NativeLifeRecordLink(event: newEvent.id, component: newEvent.components[0].id)
        #expect(moved.jobs[0].receipts == [newLink])
        #expect(moved.habits[0].occurrences.map(\.outcome) == [.consumed(actual: newEvent.id), .consumed(actual: nil)])
        #expect(moved.ownedItems.map(\.purchase) == [newLink, nil])
    }
}
