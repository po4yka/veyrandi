import Foundation
import Testing
import VeyrandiCore

@Suite struct FinancialReportOrderingTests {
    private func id(_ text: String) throws -> EntityID<LedgerEvent> {
        .init(try #require(UUID(uuidString: "\(text)-0000-0000-0000-000000000000")))
    }

    private func event(
        _ base: FinancialEngineFixture, id: EntityID<LedgerEvent>, on date: FinancialDate,
        booking: FinancialDate? = nil, recordedAt: Date = Date(timeIntervalSince1970: 0)
    ) throws -> LedgerEvent {
        let template = try base.expense("10", on: date)
        return try LedgerEvent(
            id: id, metadata: template.metadata,
            dates: .init(financialDate: date, bank: .init(booking: booking), recordedAt: recordedAt),
            content: template.content)
    }

    private func rowOrder(
        _ base: FinancialEngineFixture, events: [LedgerEvent], basis: LedgerDateBasis = .financial
    ) throws -> [EntityID<LedgerEvent>] {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: 10), reportingCurrency: .usd)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(period: .init(start: base.day, end: base.day.adding(days: 10)), dateBasis: basis)),
            currentReadBasis: base.basis)
        return try #require(result.value).rows.map(\.event.id)
    }

    @Test func rowsFollowTheSelectedDateWhateverTheEventIds() throws {
        let base = try FinancialEngineFixture()
        let first = try event(base, id: id("ffffffff"), on: base.day)
        let second = try event(base, id: id("88888888"), on: base.day.adding(days: 1))
        let third = try event(base, id: id("00000001"), on: base.day.adding(days: 2))
        #expect(try rowOrder(base, events: [third, first, second]) == [first.id, second.id, third.id])
    }

    @Test func rowsFollowTheSelectedBankDateBeforeTheFinancialDate() throws {
        let base = try FinancialEngineFixture()
        let later = try event(base, id: id("00000001"), on: base.day, booking: base.day.adding(days: 3))
        let earlier = try event(
            base, id: id("ffffffff"), on: base.day.adding(days: 1), booking: base.day.adding(days: 2))
        #expect(try rowOrder(base, events: [later, earlier], basis: .bankBooking) == [earlier.id, later.id])
    }

    @Test func sameDayRowsFollowTheRecordingInstantThenTheEventId() throws {
        let base = try FinancialEngineFixture()
        let recordedLate = try event(
            base, id: id("00000001"), on: base.day, recordedAt: Date(timeIntervalSince1970: 200))
        let recordedEarly = try event(
            base, id: id("ffffffff"), on: base.day, recordedAt: Date(timeIntervalSince1970: 100))
        let tieLow = try event(base, id: id("00000002"), on: base.day, recordedAt: Date(timeIntervalSince1970: 300))
        let tieHigh = try event(base, id: id("00000003"), on: base.day, recordedAt: Date(timeIntervalSince1970: 300))
        #expect(
            try rowOrder(base, events: [tieHigh, recordedLate, tieLow, recordedEarly])
                == [recordedEarly.id, recordedLate.id, tieLow.id, tieHigh.id])
    }
}
