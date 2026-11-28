import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDepositSourceLookupTests {
    private func settlement(
        _ fixture: NativeRecordFixture, of deposit: LedgerEvent, kind: NativeDepositSettlementKind, in book: LedgerBook
    ) throws -> (book: LedgerBook, settlement: LedgerEvent) {
        let instant = fixture.later.addingTimeInterval(1)
        let command = try NativeDeposit.prepare(
            kind, of: deposit, amount: fixture.eur("50"), on: fixture.day, book: book,
            stamp: (fixture.device, instant), operationID: UUID())
        let updated = try book.applying(command, at: instant).book
        return (updated, try #require(updated.linkedRecords(of: deposit.id).first))
    }

    @Test func aDepositIsItsOwnSource() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        let book = try fixture.book([deposit])
        #expect(NativeDeposit.source(of: deposit, in: book)?.id == deposit.id)
    }

    @Test func returnAndRetentionRecordsResolveToTheirActiveDeposit() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        for kind in [NativeDepositSettlementKind.returned, .retained] {
            let result = try settlement(fixture, of: deposit, kind: kind, in: fixture.book([deposit]))
            #expect(NativeDeposit.source(of: result.settlement, in: result.book)?.id == deposit.id)
        }
    }

    @Test func aSettlementWithoutItsDepositInTheBookHasNoSource() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        let result = try settlement(fixture, of: deposit, kind: .returned, in: fixture.book([deposit]))
        let other = try fixture.book([fixture.event(.expense, "5")])
        #expect(NativeDeposit.source(of: result.settlement, in: other) == nil)
    }

    @Test func anOrdinaryExpenseHasNoDepositSource() throws {
        let fixture = try NativeRecordFixture()
        let expense = try fixture.event(.expense, "60")
        let book = try fixture.book([expense])
        #expect(NativeDeposit.source(of: expense, in: book) == nil)
    }

    @Test func stateOfARecordWithoutDepositExposureIsRejected() throws {
        let fixture = try NativeRecordFixture()
        let expense = try fixture.event(.expense, "60")
        let book = try fixture.book([expense])
        #expect(throws: DomainValidationError.invalidState("deposit source")) {
            try NativeDeposit.state(of: expense, in: book)
        }
    }
}
