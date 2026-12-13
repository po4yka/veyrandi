import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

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

    @Test func exportKeepsRetainedValueAndForeignCostSeparateFromCash() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        let book = try settleUSD(fixture, .retained, deposit, "50", fixture.book([deposit]), step: 1)
        let retained = try #require(book.linkedRecords(of: deposit.id).first)
        let csv = try NativeRecordCSV.encode([deposit.id, retained.id], book: book)
        let rows = try NativeBankFileReader.read(csv.data, fileName: "Records.csv").sheets[0].rows
        try #require(rows.count == 2 && rows.allSatisfy { $0.count == 17 })
        #expect(rows.map { $0[1] } == ["depositExposure", "retainedDeposit"])
        #expect(rows.map { $0[2] } == ["-91.5", "0"])
        #expect(rows.map { $0[3] } == ["EUR", "EUR"])
        #expect(rows.map { $0[15] } == ["100", "50"])
        #expect(rows.map { $0[16] } == ["USD", "USD"])
        let statement = try NativeRecordListing.statement(
            .init(spaceID: fixture.space, id: fixture.base.sourceUnit.id), book: book, through: fixture.day)
        let originals = statement.lines.flatMap { NativeRecordListing.originalAmounts(in: $0.event, for: $0.movements) }
        #expect(try originals.map(\.amount) == [Money("100", currency: .usd), Money("50", currency: .usd)])
        #expect(NativeRecordListing.originalAmounts(in: retained, for: []).isEmpty)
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
        var instant = fixture.later.addingTimeInterval(2)
        book = try book.applying(
            NativeRecordActions.trash(
                [fixture.reference(earlier)], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
        let earlierGroup = try #require(book.trash.first).group
        book = try settle(fixture, .returned, deposit, "100", book, step: 3)
        instant = fixture.later.addingTimeInterval(4)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: earlierGroup.id), book: book, deviceID: fixture.device,
                operationID: UUID(), at: instant)
        }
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

    private func foreignDeposit(
        _ fixture: NativeRecordFixture, usd: String = "100", cash: String = "-91.50",
        pair: CurrencyPair = .init(source: .usd, destination: .eur), rate: String = "0.915"
    ) throws -> LedgerEvent {
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: pair, rate: ExactDecimal(rate), provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(
            metadata: metadata, purpose: .depositExposure, amount: Money(usd, currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur(cash))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
    }

    private func settleUSD(
        _ fixture: NativeRecordFixture, _ kind: NativeDepositSettlementKind, _ deposit: LedgerEvent, _ amount: String,
        _ book: LedgerBook, step: Double, replacing: LedgerEvent? = nil
    ) throws -> LedgerBook {
        let instant = fixture.later.addingTimeInterval(step)
        let command = try NativeDeposit.prepare(
            kind, of: deposit, amount: Money(amount, currency: .usd), on: fixture.day, book: book,
            stamp: (fixture.device, instant), operationID: UUID(), replacing: replacing)
        return try book.applying(command, at: instant).book
    }

    private func trash(
        _ fixture: NativeRecordFixture, _ event: LedgerEvent, _ book: LedgerBook, step: Double
    ) throws -> LedgerBook {
        let instant = fixture.later.addingTimeInterval(step)
        return try book.applying(
            NativeRecordActions.trash(
                [fixture.reference(event)], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
    }

    private func restore(
        _ fixture: NativeRecordFixture, _ group: TrashGroup, _ book: LedgerBook, step: Double
    ) throws -> LedgerBook {
        let instant = fixture.later.addingTimeInterval(step)
        return try book.applying(
            NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: group.id), book: book, deviceID: fixture.device,
                operationID: UUID(), at: instant),
            at: instant
        ).book
    }

    private func cash(_ deposit: LedgerEvent, _ book: LedgerBook) -> [Money] {
        book.linkedRecords(of: deposit.id).flatMap(\.movements).map(\.amount)
    }

    @Test func aRetentionIsNotCountedAsReturnedCash() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try settleUSD(fixture, .retained, deposit, "33.34", book, step: 3)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("469.49"))
    }

    @Test func returnsCloseADepositAtAnInexactRate() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 3)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(cash(deposit, book) == [try fixture.eur("30.50"), try fixture.eur("30.49"), try fixture.eur("30.51")])
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func returnsCloseADepositAtAnExactRateWithTies() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture, usd: "30", cash: "-15", rate: "0.5")
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 2)
        book = try settleUSD(fixture, .returned, deposit, "9.98", book, step: 3)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test(arguments: [("2", "-50"), ("3", "-33.33")])
    func anExactInverseRateClosesADeposit(rate: String, paid: String) throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(
            fixture, cash: paid, pair: .init(source: .eur, destination: .usd), rate: rate)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "66.67", book, step: 2)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func editingAReturnKeepsTheCashOnTheExactTotal() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        let first = try #require(book.linkedRecords(of: deposit.id).first)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 3)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try settleUSD(fixture, .returned, deposit, "33.35", book, step: 4, replacing: first)
        }
        book = try settleUSD(fixture, .returned, deposit, "10", book, step: 4, replacing: first)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("478.65"))
        let current = try #require(book.events.first { $0.id == first.id })
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 5, replacing: current)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func restoreKeepsAClosedDepositOnItsCash() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        let first = try #require(book.linkedRecords(of: deposit.id).first)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try trash(fixture, first, book, step: 3)
        let group = try #require(book.trash.first).group
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 4)
        book = try restore(fixture, group, book, step: 5)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func restoreAfterTwoTrashesClosesExactly() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture, usd: "30", cash: "-15", rate: "0.5")
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 1)
        let first = try #require(book.linkedRecords(of: deposit.id).first)
        book = try trash(fixture, first, book, step: 2)
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 3)
        let second = try #require(book.linkedRecords(of: deposit.id).first)
        book = try trash(fixture, second, book, step: 4)
        book = try settleUSD(fixture, .returned, deposit, "9.98", book, step: 5)
        for (step, entry) in book.trash.enumerated() {
            book = try restore(fixture, entry.group, book, step: 6 + Double(step))
        }
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func restoreAfterAnEditThatKeepsItsAmountClosesExactly() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture)
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "33.33", book, step: 2)
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 3)
        let linked = book.linkedRecords(of: deposit.id)
        let middle = try #require(linked.first { $0.movements.first?.amount == (try? fixture.eur("30.49")) })
        let last = try #require(linked.first { $0.movements.first?.amount == (try? fixture.eur("30.51")) })
        book = try trash(fixture, middle, book, step: 4)
        let group = try #require(book.trash.first).group
        book = try settleUSD(fixture, .returned, deposit, "33.34", book, step: 5, replacing: last)
        book = try restore(fixture, group, book, step: 6)
        #expect(try NativeDeposit.state(of: deposit, in: book).outstanding.isZero)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func restoreFitsWhenTheOutstandingAmountFits() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture, usd: "30", cash: "-15", rate: "0.5")
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 1)
        book = try settleUSD(fixture, .returned, deposit, "10.01", book, step: 2)
        let second = try #require(
            book.linkedRecords(of: deposit.id).first { $0.movements.first?.amount == (try? fixture.eur("5.01")) })
        book = try trash(fixture, second, book, step: 3)
        let group = try #require(book.trash.first).group
        book = try settleUSD(fixture, .returned, deposit, "9.98", book, step: 4)
        book = try restore(fixture, group, book, step: 5)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("500"))
    }

    @Test func restoreAboveTheCashLimitIsRefused() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try foreignDeposit(fixture, usd: "0.05", cash: "-0.02", rate: "0.5")
        var book = try fixture.book([deposit])
        book = try settleUSD(fixture, .returned, deposit, "0.02", book, step: 1)
        let first = try #require(book.linkedRecords(of: deposit.id).first)
        book = try trash(fixture, first, book, step: 2)
        let group = try #require(book.trash.first).group
        book = try settleUSD(fixture, .returned, deposit, "0.03", book, step: 3)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try restore(fixture, group, book, step: 4)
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
        #expect(try fixture.balance(fixture.base.sourceUnit, in: after) == fixture.eur("480"))
        #expect(try NativeDeposit.state(of: deposit, in: after).outstanding == Money("40", currency: .usd))
    }
}
