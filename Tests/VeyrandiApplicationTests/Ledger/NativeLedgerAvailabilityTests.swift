import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLedgerAvailabilityTests {
    private let fixture: NativeRecordFixture
    private let purchase: LedgerEvent
    private let book: LedgerBook
    private let unit: ScopedReference<AccountUnit>
    private let foreignUnit: ScopedReference<AccountUnit>

    init() throws {
        fixture = try NativeRecordFixture()
        purchase = try fixture.event(.expense, "60", category: fixture.food)
        book = try fixture.book([purchase])
        unit = .init(spaceID: fixture.space, id: fixture.base.sourceUnit.id)
        foreignUnit = .init(spaceID: SpaceID(), id: fixture.base.sourceUnit.id)
    }

    @Test func anchoredBalanceIsReadOrNil() throws {
        let later = try fixture.day.adding(days: 30)
        let earlier = try fixture.day.adding(days: -30)
        #expect(book.anchoredBalanceIfAvailable(for: unit, asOf: later) == (try fixture.eur("440")))
        #expect(book.anchoredBalanceIfAvailable(for: foreignUnit, asOf: later) == nil)
        let basis = try book.balance(for: unit, asOf: earlier).basis
        if case .anchored = basis { return }
        #expect(book.anchoredBalanceIfAvailable(for: unit, asOf: earlier) == nil)
    }

    @Test func reconciliationIsMadeOrNil() throws {
        let cutoff = try fixture.day.adding(days: 30)
        let statement = try fixture.eur("450")
        let expected = try book.reconcile(unit: unit, asOf: cutoff, statement: statement, at: fixture.later)
        let found = try #require(
            book.reconcileIfAvailable(unit: unit, asOf: cutoff, statement: statement, at: fixture.later))
        #expect(found.basis == expected.basis)
        #expect(found.differenceIfAvailable == (try fixture.eur("10")))
        #expect(
            book.reconcileIfAvailable(unit: foreignUnit, asOf: cutoff, statement: statement, at: fixture.later) == nil)
    }

    @Test func subtractionIsMadeOrNil() throws {
        let ten = try fixture.eur("10")
        #expect(ten.subtractingIfAvailable(try fixture.eur("4")) == (try fixture.eur("6")))
        #expect(ten.subtractingIfAvailable(try Money("4", currency: .usd)) == nil)
    }

    @Test func balanceHistoryIsMadeOrNil() throws {
        let today = try fixture.day.adding(days: 3)
        let expected = try NativeBalanceHistory.make(book: book, unit: unit, today: today)
        let found = try #require(NativeBalanceHistory.makeIfAvailable(book: book, unit: unit, today: today))
        #expect(found.state == expected.state)
        #expect(found.points.count == expected.points.count)
        #expect(NativeBalanceHistory.makeIfAvailable(book: book, unit: foreignUnit, today: today) == nil)
    }

    @Test func depositStateIsReadOrNil() throws {
        let deposit = try fixture.event(.depositExposure, "200")
        let withDeposit = try fixture.book([deposit])
        let expected = try NativeDeposit.state(of: deposit, in: withDeposit)
        let found = try #require(NativeDeposit.stateIfAvailable(of: deposit, in: withDeposit))
        #expect(found.outstanding == expected.outstanding)
        #expect(NativeDeposit.stateIfAvailable(of: purchase, in: book) == nil)
    }

    @Test func refundAmountsAreReadOrNil() throws {
        #expect(NativePurchaseRefund.remainingIfAvailable(of: purchase, in: book) == (try fixture.eur("60")))
        let shares = NativePurchaseRefund.sharesIfAvailable(
            of: purchase, amount: try fixture.eur("10"), in: book, categories: [:])
        #expect(shares.map(\.part.amount) == [try fixture.eur("10")])
        #expect(shares.map(\.part.category) == [fixture.reference(fixture.food)])
    }

    @Test func rateDifferenceIsReadOrNil() throws {
        let foreign = try foreignPurchase()
        let foreignBook = try fixture.book([foreign])
        let amount = try Money("40", currency: .usd)
        let credited = try fixture.eur("19.37")
        #expect(
            NativePurchaseRefund.rateDifferenceIfAvailable(
                of: foreign, amount: amount, credited: credited, in: foreignBook) == (try fixture.eur("-0.63")))
        let dollars = try Money("19.37", currency: .usd)
        #expect(
            NativePurchaseRefund.rateDifferenceIfAvailable(
                of: foreign, amount: amount, credited: dollars, in: foreignBook) == nil)
        #expect(
            NativePurchaseRefund.rateDifferenceIfAvailable(
                of: purchase, amount: credited, credited: credited, in: book) == nil)
    }

    @Test func splitRemainderIsReadOrNil() throws {
        let remainder = NativeRecordSplit.remainderIfAvailable(of: purchase, amounts: [try fixture.eur("20")])
        #expect(remainder == (try fixture.eur("40")))
        #expect(NativeRecordSplit.remainderIfAvailable(of: purchase, amounts: [try Money("1", currency: .usd)]) == nil)
    }

    @Test func templateIsMadeOrNil() throws {
        let seed = try #require(NativeTemplateSeed.templateIfAvailable(from: purchase, in: book, at: fixture.later))
        #expect(seed.candidate.purpose == .expense)
        #expect(seed.candidate.amount == (try fixture.eur("60")))
        let other = try NativeRecordFixture()
        let alien = try other.event(.expense, "5")
        #expect(NativeTemplateSeed.templateIfAvailable(from: alien, in: book, at: fixture.later) == nil)
    }

    @Test func monthStepIsMadeOrNil() throws {
        let start = try FinancialDate(year: 2026, month: 9, day: 24)
        let range = try FinancialDateRange(start: start, end: start)
        let expected = try NativeMonthStep.step(range, by: 1)
        #expect(NativeMonthStep.stepIfAvailable(range, by: 1) == expected)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        let edge = try FinancialDateRange(start: last, end: last)
        #expect(NativeMonthStep.stepIfAvailable(edge, by: 1) == nil)
    }

    @Test func waitMatchesAndVarianceAreReadOrNil() throws {
        let metadata = try fixture.metadata
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: fixture.eur("240"))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.base.sourceUnit,
            amount: fixture.eur("-240"))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(components: [part], movements: [move], annotations: .init(note: "desk")))
        let ledger = try fixture.book([event])
        let wait = try NativePurchaseWait(
            name: "Desk", price: fixture.eur("240"), startedAt: fixture.base.instant, tierDays: 7,
            timeZoneIdentifier: "UTC")
        let waits = NativePurchaseBook(waits: [wait])
        let matches = NativeWaitDecisions.matchesIfAvailable(for: event.id, book: waits, ledger: ledger)
        #expect(matches.map(\.id) == [wait.id])
        #expect(
            NativeWaitDecisions.varianceIfAvailable(wait, actual: try fixture.eur("235")) == (try fixture.eur("-5")))
        #expect(NativeWaitDecisions.varianceIfAvailable(wait, actual: try Money("235", currency: .usd)) == nil)
    }

    private func foreignPurchase() throws -> LedgerEvent {
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-50"))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
    }
}
