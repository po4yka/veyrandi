import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtScenario {
    let fixture: NativeEntryFixture
    var book: LedgerBook
    var clock: Date

    init(fixture: NativeEntryFixture) throws {
        self.fixture = fixture
        clock = fixture.instant
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }
    var read: FinancialEngineRead { get throws { try fixture.read(book) } }
    func eur(_ value: String) throws -> Money { try Money(value, currency: .eur) }

    mutating func commit(_ command: LedgerCommand) throws {
        clock.addTimeInterval(1)
        book = try book.applying(command, at: clock).book
    }

    mutating func debt(
        _ name: String, principal: String, rate: String? = nil, minimum: String? = nil, priority: Int = 1000,
        pause: FinancialDateRange? = nil, opened: FinancialDate? = nil
    ) throws -> EntityID<Debt> {
        var input = NativeDebtInput(spaceID: fixture.space, opened: opened ?? fixture.day)
        input.name = name; input.currency = .eur; input.direction = .owed
        input.policy = .init(dayCount: .actual360, accrual: rate == nil ? .interestFree : .datedTerms)
        input.annualRate = try rate.map { try ExactDecimal($0) }
        input.repayment = try .init(minimum: minimum.map { try eur($0) }, priority: priority, pause: pause)
        try commit(
            NativeDebtPreparation.prepare(
                input, principal: eur(principal), read: read, deviceID: fixture.device, at: clock
            ).command)
        return input.debtID
    }

    func plan(_ id: EntityID<Debt>) throws -> DebtPlan {
        try #require(book.capital.debts.first { $0.debt.id == id })
    }

    func position(_ id: EntityID<Debt>, on day: FinancialDate) throws -> DebtPosition {
        let basis = try read.basis
        return try #require(
            try DebtEngine.evaluate(
                plan(id).calculation(events: book.events),
                context: .init(basis: basis, cutoff: day, reportingCurrency: .eur), currentBasis: basis
            ).value)
    }

    func change() throws -> NativeDebtSettlementChangePreparation.Context {
        try .init(
            read: read, deviceID: fixture.device, operationID: UUID(), instant: clock, cutoff: fixture.day,
            timeZoneIdentifier: "UTC")
    }

    mutating func repay(
        _ id: EntityID<Debt>, principal: String, on date: FinancialDate? = nil
    ) throws -> EntityID<DebtSettlement> {
        var input = try NativeDebtRepaymentInput(source: plan(id), cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.date = date ?? fixture.day
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        try commit(
            NativeDebtRepaymentPreparation.prepare(
                input, amounts: .init(principal: eur(principal), interest: eur("0"), fees: eur("0")), read: read,
                deviceID: fixture.device, at: clock
            ).command)
        return input.settlementID
    }

    func cash() throws -> BalanceBasis {
        try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
    }
}

struct NativeDebtHistoryTests {
    @Test func aDatedRateChangeKeepsTheEarlierRateAndAccruesExactly() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12")
        let change = try scenario.fixture.day.adding(days: 30)
        let term = EntityID<DebtTerms>()
        try scenario.commit(
            NativeDebtAdjustmentPreparation.rate(
                ExactDecimal("0.06"), effective: change, termID: term, source: scenario.plan(id), operationID: UUID(),
                read: scenario.read, deviceID: scenario.fixture.device, at: scenario.clock
            ).command)
        let terms = try scenario.plan(id).terms
        #expect(terms.map(\.annualRate) == [try ExactDecimal("0.12"), try ExactDecimal("0.06")])
        #expect(terms[0].effective.end == (try change.adding(days: -1)))
        let position = try scenario.position(id, on: scenario.fixture.day.adding(days: 60))
        #expect(position.interest == MoneyCalculations.quantity(try scenario.eur("15")))
        #expect(try scenario.cash() == .anchored(scenario.eur("500")))
    }

    @Test func aDatedFeeAddsToTheDebtOnItsDateWithoutCash() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "1000")
        let date = try scenario.fixture.day.adding(days: 10)
        try scenario.commit(
            NativeDebtAdjustmentPreparation.fee(
                scenario.eur("7.50"), date: date, source: scenario.plan(id), operationID: UUID(),
                read: scenario.read, deviceID: scenario.fixture.device, at: scenario.clock
            ).command)
        #expect(try scenario.position(id, on: date.adding(days: -1)).fees.value.isZero)
        #expect(try scenario.position(id, on: date).fees == MoneyCalculations.quantity(scenario.eur("7.50")))
        #expect(try scenario.cash() == .anchored(scenario.eur("500")))
    }

    @Test func aWaiverNeedsAReasonStaysWithinTheOutstandingAmountAndMovesNoCash() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "100")
        let day = scenario.fixture.day
        let zero = try scenario.eur("0")
        #expect(throws: DomainValidationError.invalidValue("debt settlement reason")) {
            try NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: scenario.eur("10"), interest: zero, fees: zero, date: day,
                reason: "  ", context: scenario.change())
        }
        #expect(throws: DomainValidationError.debtWaiverExceedsOutstanding) {
            try NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: scenario.eur("100.01"), interest: zero, fees: zero,
                date: day, reason: "Agreed", context: scenario.change())
        }
        let prepared = try NativeDebtSettlementChangePreparation.waiver(
            debt: id, settlementID: .init(), principal: scenario.eur("40"), interest: zero, fees: zero, date: day,
            reason: " Agreed ", context: scenario.change())
        #expect(prepared.projection.after.principal == MoneyCalculations.quantity(try scenario.eur("60")))
        let events = scenario.book.events
        try scenario.commit(prepared.command)
        #expect(scenario.book.events == events)
        #expect(try scenario.plan(id).settlements.first?.reason == "Agreed")
        #expect(try scenario.position(id, on: day).waived == MoneyCalculations.quantity(scenario.eur("40")))
    }

    @Test func aReversalRemovesThePaymentAndItsCashAndCannotRepeatOrRestoreAlone() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "100")
        let settlement = try scenario.repay(id, principal: "70")
        let day = scenario.fixture.day
        #expect(try scenario.cash() == .anchored(scenario.eur("430")))
        #expect(throws: DomainValidationError.invalidValue("debt settlement reason")) {
            try NativeDebtSettlementChangePreparation.reversal(
                debt: id, settlement: settlement, reason: "", context: scenario.change())
        }
        let prepared = try NativeDebtSettlementChangePreparation.reversal(
            debt: id, settlement: settlement, reason: "Wrong account", context: scenario.change())
        #expect(prepared.projection.before.principal == MoneyCalculations.quantity(try scenario.eur("30")))
        #expect(prepared.projection.after.principal == MoneyCalculations.quantity(try scenario.eur("100")))
        #expect(prepared.projection.event != nil)
        try scenario.commit(prepared.command)
        #expect(try scenario.cash() == .anchored(scenario.eur("500")))
        #expect(try scenario.position(id, on: day).principal == MoneyCalculations.quantity(scenario.eur("100")))
        let retained = try #require(try scenario.plan(id).settlements.first)
        #expect(retained.reversalReason == "Wrong account")
        #expect(!retained.settlement.metadata.state.hasFinancialEffect)
        #expect(throws: DomainValidationError.debtSettlementUnavailable) {
            try NativeDebtSettlementChangePreparation.reversal(
                debt: id, settlement: settlement, reason: "Again", context: scenario.change())
        }
        let group = try #require(scenario.book.trash.last?.group.id)
        let event = try #require(
            prepared.projection.event.flatMap { value in scenario.book.events.first { $0.id == value.id } })
        #expect(throws: DomainValidationError.invalidState("debt cash requires reviewed command")) {
            let identity = try CommandIdentity(
                payloadDigest: "restore",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: scenario.fixture.space, id: event.id)),
                        revision: event.metadata.revision)
                ])
            _ = try scenario.book.applying(
                scenario.fixture.command("restore", [.restore(group)], identity: identity), at: scenario.clock)
        }
    }

    @Test func aRateChangeOnOrBeforeASettlementIsRefused() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let day = scenario.fixture.day
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.10", opened: day.adding(days: -60))
        let zero = try scenario.eur("0")
        try scenario.commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: zero, interest: scenario.eur("10"), fees: zero,
                date: day.adding(days: -10), reason: "Agreed", context: scenario.change()
            ).command)
        func rate(on date: FinancialDate) throws -> NativeDebtPrepared {
            try NativeDebtAdjustmentPreparation.rate(
                ExactDecimal("0.01"), effective: date, termID: .init(), source: scenario.plan(id), operationID: UUID(),
                read: scenario.read, deviceID: scenario.fixture.device, at: scenario.clock)
        }
        #expect(throws: DomainValidationError.self) { try rate(on: day.adding(days: -60)) }
        #expect(throws: DomainValidationError.self) { try rate(on: day.adding(days: -10)) }
        _ = try rate(on: day.adding(days: -9))
        var edit = try NativeDebtInput(editing: scenario.plan(id))
        edit.annualRate = try ExactDecimal("0.01")
        #expect(throws: DomainValidationError.self) {
            try NativeDebtPreparation.prepare(
                edit, principal: scenario.eur("1000"), read: scenario.read, deviceID: scenario.fixture.device,
                at: scenario.clock)
        }
    }

    /// A fee follows the date rule of a rate change: not before the debt opens and not in the settled basis.
    @Test func aFeeBeforeTheOpeningOrInTheSettledBasisIsRefused() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let day = scenario.fixture.day
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.10", opened: day.adding(days: -60))
        let zero = try scenario.eur("0")
        try scenario.commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: zero, interest: scenario.eur("10"), fees: zero,
                date: day.adding(days: -10), reason: "Agreed", context: scenario.change()
            ).command)
        func fee(on date: FinancialDate) throws -> NativeDebtPrepared {
            try NativeDebtAdjustmentPreparation.fee(
                scenario.eur("5"), date: date, source: scenario.plan(id), operationID: UUID(), read: scenario.read,
                deviceID: scenario.fixture.device, at: scenario.clock)
        }
        #expect(throws: DomainValidationError.invalidValue("debt fee date")) { try fee(on: day.adding(days: -61)) }
        #expect(throws: DomainValidationError.debtBasisSettled) { try fee(on: day.adding(days: -10)) }
        _ = try fee(on: day.adding(days: -9))
    }

    @Test func aRateChangeBeforeALaterTermKeepsThatTerm() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let day = scenario.fixture.day
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12")
        func change(_ rate: String, _ date: FinancialDate) throws {
            try scenario.commit(
                NativeDebtAdjustmentPreparation.rate(
                    ExactDecimal(rate), effective: date, termID: .init(), source: scenario.plan(id),
                    operationID: UUID(), read: scenario.read, deviceID: scenario.fixture.device, at: scenario.clock
                ).command)
        }
        try change("0.06", day.adding(days: 60))
        try change("0.03", day.adding(days: 30))
        let terms = try scenario.plan(id).terms
        #expect(terms.map(\.annualRate.canonicalString) == ["0.12", "0.03", "0.06"])
        #expect(terms[1].effective.end == (try day.adding(days: 59)))
        // 10 + 2.5 + 5 on ACT/360 over three periods of 30 days.
        let interest = try scenario.position(id, on: day.adding(days: 90)).interest
        #expect(interest == MoneyCalculations.quantity(try scenario.eur("17.50")))
    }

    @Test func aWaiverBeforeALaterSettlementIsRefused() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let day = scenario.fixture.day
        let id = try scenario.debt("Loan", principal: "100", opened: day.adding(days: -20))
        _ = try scenario.repay(id, principal: "100", on: day.adding(days: -5))
        let zero = try scenario.eur("0")
        #expect(throws: DomainValidationError.self) {
            try NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: scenario.eur("60"), interest: zero, fees: zero,
                date: day.adding(days: -10), reason: "Agreed", context: scenario.change())
        }
    }

    @Test func aSettledDebtKeepsItsReviewedBasisUntilTheReversal() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "100")
        let settlement = try scenario.repay(id, principal: "70")
        var edit = try NativeDebtInput(editing: scenario.plan(id))
        #expect(throws: DomainValidationError.invalidState("settled debt basis")) {
            try NativeDebtPreparation.prepare(
                edit, principal: scenario.eur("120"), read: scenario.read, deviceID: scenario.fixture.device,
                at: scenario.clock)
        }
        edit.name = "Family loan"
        _ = try NativeDebtPreparation.prepare(
            edit, principal: scenario.eur("100"), read: scenario.read, deviceID: scenario.fixture.device,
            at: scenario.clock)
        try scenario.commit(
            NativeDebtSettlementChangePreparation.reversal(
                debt: id, settlement: settlement, reason: "Wrong account", context: scenario.change()
            ).command)
        let free = try NativeDebtInput(editing: scenario.plan(id))
        _ = try NativeDebtPreparation.prepare(
            free, principal: scenario.eur("120"), read: scenario.read, deviceID: scenario.fixture.device,
            at: scenario.clock)
    }

    @Test func aLinkedCreditDebtBalancesItsPrincipalAcrossBothAccounts() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let fixture = scenario.fixture
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let card = try Account(metadata: metadata, name: "Card", type: .credit)
        let cardUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: card.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: cardUnit, amount: scenario.eur("-100"), date: fixture.day)
        try scenario.commit(fixture.command("card", [.account(card), .unit(cardUnit), .opening(opening)]))
        var input = NativeDebtInput(spaceID: fixture.space, opened: fixture.day)
        input.name = "Card debt"; input.currency = .eur; input.direction = .owed
        input.policy = .init(accrual: .interestFree)
        input.linkedUnit = .init(spaceID: fixture.space, id: cardUnit.id)
        try scenario.commit(
            NativeDebtPreparation.prepare(
                input, principal: scenario.eur("100"), read: scenario.read, deviceID: fixture.device, at: scenario.clock
            ).command)
        _ = try scenario.repay(input.debtID, principal: "40")
        #expect(try scenario.cash() == .anchored(scenario.eur("460")))
        #expect(
            try scenario.book.balance(for: .init(spaceID: fixture.space, id: cardUnit.id), asOf: fixture.day).basis
                == .anchored(scenario.eur("-60")))
        #expect(
            try scenario.position(input.debtID, on: fixture.day).principal
                == MoneyCalculations.quantity(scenario.eur("60")))
    }

    @Test func aLinkedAccountMustBeAnActiveCreditUnitOfTheDebtCurrency() throws {
        let scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        var input = NativeDebtInput(spaceID: scenario.fixture.space, opened: scenario.fixture.day)
        input.name = "Bad link"; input.currency = .eur; input.direction = .owed
        input.policy = .init(accrual: .interestFree)
        input.linkedUnit = .init(spaceID: scenario.fixture.space, id: scenario.fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.invalidState("debt linked account unavailable")) {
            try NativeDebtPreparation.prepare(
                input, principal: scenario.eur("100"), read: scenario.read, deviceID: scenario.fixture.device,
                at: scenario.clock)
        }
    }

    @Test func aReversedWaiverRestoresTheAmount() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let id = try scenario.debt("Loan", principal: "100")
        let zero = try scenario.eur("0")
        let settlement = EntityID<DebtSettlement>()
        try scenario.commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: settlement, principal: scenario.eur("40"), interest: zero, fees: zero,
                date: scenario.fixture.day, reason: "Agreed", context: scenario.change()
            ).command)
        let prepared = try NativeDebtSettlementChangePreparation.reversal(
            debt: id, settlement: settlement, reason: "Lender refused", context: scenario.change())
        #expect(prepared.projection.event == nil)
        try scenario.commit(prepared.command)
        #expect(
            try scenario.position(id, on: scenario.fixture.day).principal
                == MoneyCalculations.quantity(scenario.eur("100")))
    }
}
