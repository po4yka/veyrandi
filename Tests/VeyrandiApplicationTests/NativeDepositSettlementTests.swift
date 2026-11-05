import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Worked example: 500 EUR opening, a 200 EUR deposit leaves 300. A 120 return brings 420. A 50 retention moves no
/// cash. Exposure goes 200, 80, 30.
struct NativeDepositSettlementTests {
    private func settle(
        _ fixture: NativeRecordFixture, _ kind: NativeDepositSettlementKind, _ deposit: LedgerEvent, _ amount: String,
        _ book: LedgerBook, on day: FinancialDate? = nil, replacing: LedgerEvent? = nil, step: Double = 1
    ) throws -> LedgerBook {
        let instant = fixture.later.addingTimeInterval(step)
        let command = try NativeDeposit.prepare(
            kind, of: deposit, amount: fixture.eur(amount), on: day ?? fixture.day, book: book,
            stamp: (fixture.device, instant), operationID: UUID(), replacing: replacing)
        return try book.applying(command, at: instant).book
    }

    @Test func returnRestoresCashAndRetentionMovesNoneAndExposureFollows() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        var book = try fixture.book([deposit])
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("300"))

        book = try settle(fixture, .returned, deposit, "120", book)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("420"))

        book = try settle(fixture, .retained, deposit, "50", book, step: 2)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("420"))

        let state = try NativeDeposit.state(of: deposit, in: book)
        #expect(state.paid == (try fixture.eur("200")))
        #expect(state.returned == (try fixture.eur("120")))
        #expect(state.retained == (try fixture.eur("50")))
        #expect(state.outstanding == (try fixture.eur("30")))
        let purposes = book.linkedRecords(of: deposit.id).flatMap(\.components).map(\.purpose)
        #expect(Set(purposes) == [.depositReturn, .retainedDeposit])
    }

    @Test func settlementLimitsAreEnforced() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        let book = try fixture.book([deposit])
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try settle(fixture, .returned, deposit, "200.01", book)
        }
        #expect(throws: DomainValidationError.invalidValue("settlement date")) {
            try settle(fixture, .retained, deposit, "10", book, on: fixture.day.adding(days: -1))
        }
        let expense = try fixture.event(.expense, "60")
        #expect(throws: DomainValidationError.invalidState("deposit source")) {
            try settle(fixture, .returned, expense, "10", fixture.book([expense]))
        }
    }

    @Test func editingASettlementExcludesItFromTheLimitAndKeepsItsIdentity() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        let first = try settle(fixture, .returned, deposit, "150", fixture.book([deposit]))
        let settlement = try #require(first.linkedRecords(of: deposit.id).first)
        let edited = try settle(fixture, .returned, deposit, "200", first, replacing: settlement, step: 2)
        #expect(edited.linkedRecords(of: deposit.id).map(\.id) == [settlement.id])
        #expect(try fixture.balance(fixture.base.sourceUnit, in: edited) == fixture.eur("500"))
        #expect(try NativeDeposit.state(of: deposit, in: edited).outstanding == fixture.eur("0"))
    }

    @Test func trashMovesTheDepositWithActiveSettlementsAndRestoreRechecksTheLimit() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        var book = try settle(fixture, .returned, deposit, "150", fixture.book([deposit]))
        let earlier = try #require(book.linkedRecords(of: deposit.id).first)
        // The first return goes to Trash, and a new return takes its place.
        var instant = fixture.later.addingTimeInterval(2)
        book = try book.applying(
            NativeRecordActions.trash(
                [fixture.reference(earlier)], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
        let earlierGroup = try #require(book.trash.first).group
        book = try settle(fixture, .returned, deposit, "100", book, step: 3)
        // 150 + 100 is more than the 200 deposit.
        instant = fixture.later.addingTimeInterval(4)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: earlierGroup.id), book: book, deviceID: fixture.device,
                operationID: UUID(), at: instant)
        }
        // Trash of the deposit takes the active return and leaves the older group alone.
        book = try book.applying(
            NativeRecordActions.trash(
                [fixture.reference(deposit)], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
        #expect(book.trash.count == 2)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
        let group = try #require(book.trash.first { $0.group.id != earlierGroup.id }).group
        instant = fixture.later.addingTimeInterval(5)
        book = try book.applying(
            NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: group.id), book: book, deviceID: fixture.device,
                operationID: UUID(), at: instant),
            at: instant
        ).book
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("400"))
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding == fixture.eur("100"))
    }

    private func foreignDeposit(_ fixture: NativeRecordFixture) throws -> LedgerEvent {
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.915"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(
            metadata: metadata, purpose: .depositExposure, amount: Money("100", currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-91.50"))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
    }

    private func settleUSD(
        _ fixture: NativeRecordFixture, _ kind: NativeDepositSettlementKind, _ deposit: LedgerEvent, _ amount: String,
        _ book: LedgerBook, step: Double
    ) throws -> LedgerBook {
        let instant = fixture.later.addingTimeInterval(step)
        let command = try NativeDeposit.prepare(
            kind, of: deposit, amount: Money(amount, currency: .usd), on: fixture.day, book: book,
            stamp: (fixture.device, instant), operationID: UUID())
        return try book.applying(command, at: instant).book
    }

    /// 33.33 USD at 0.915 returns 30.50 EUR. A retention moves no cash, so it can close what rounding leaves.
    @Test func aRetentionIsNotCountedAsReturnedCash() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try settleUSD(fixture, .retained, deposit, "33.34", book, step: 3)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        // 500 - 91.50 + 61.00.
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("469.50"))
    }

    /// Outstanding fits, but 30.50 + 30.50 + 30.51 EUR is more cash than the 91.50 EUR the deposit took.
    @Test func restoreRechecksTheCashLimit() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        let first = try #require(book.linkedRecords(of: deposit.id).first)
        var instant = fixture.later.addingTimeInterval(3)
        book = try book.applying(
            NativeRecordActions.trash(
                [fixture.reference(first)], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
        let group = try #require(book.trash.first).group
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 4)
        instant = fixture.later.addingTimeInterval(5)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: group.id), book: book, deviceID: fixture.device,
                operationID: UUID(), at: instant)
        }
    }

    @Test func aForeignDepositSettlesAtItsAcceptedRate() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(
            metadata: metadata, purpose: .depositExposure, amount: Money("100", currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-50"))
        let deposit = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
        let book = try fixture.book([deposit])
        let instant = fixture.later
        let command = try NativeDeposit.prepare(
            .returned, of: deposit, amount: Money("60", currency: .usd), on: fixture.day, book: book,
            stamp: (fixture.device, instant), operationID: UUID())
        let after = try book.applying(command, at: instant).book
        // 500 - 50 + 30: the 60 USD return uses the accepted 0.5, not a current rate.
        #expect(try fixture.balance(fixture.base.sourceUnit, in: after) == fixture.eur("480"))
        #expect(try NativeDeposit.state(of: deposit, in: after).outstanding == Money("40", currency: .usd))
    }
}
