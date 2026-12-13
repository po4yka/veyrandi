import Foundation
import Testing
import VeyrandiCore

@Suite struct LifeAuditRegressionTests {
    @Test(arguments: [false, true])
    func billActualCapUsesAcceptedConversion(_ inverse: Bool) throws {
        let base = try FinancialEngineFixture()
        let expense = try base.expense("100")
        let bill = try SplitBill(
            metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: base.metadata.spaceID, id: #require(expense.components.first).id),
            total: Money("100", currency: .usd))
        let billRef = ScopedReference(spaceID: base.metadata.spaceID, id: bill.id)
        let guest = try BillParticipant(metadata: base.metadata, bill: billRef, name: "Guest")
        let share = try BillShare(
            metadata: base.metadata, bill: billRef,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: guest.id),
                amount: Money("100", currency: .usd), personal: false))
        let unit = try AccountUnit(
            metadata: base.metadata, account: base.unit.account, currency: .eur)
        let actual = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal, amount: Money("40", currency: .eur))
        let accepted = try ExchangeRateBasis(
            pair: inverse ? .init(source: .eur, destination: .usd) : .init(source: .usd, destination: .eur),
            rate: ExactDecimal(inverse ? "0.5" : "2"),
            provenance: .init(source: "Synthetic accepted rate", date: base.day))
        let market = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("3"),
            provenance: .init(source: "Synthetic current rate", date: base.day))
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: actual.id),
            unit: unit, amount: actual.amount)
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [actual], movements: [movement],
                annotations: .init(conversionRates: [accepted])))
        let settlement = try BillSettlement(
            metadata: base.metadata, share: .init(spaceID: base.metadata.spaceID, id: share.id), date: base.day,
            amount: Money("20", currency: .usd),
            kind: .received(.init(spaceID: base.metadata.spaceID, id: actual.id)))
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day, reportingCurrency: .usd, rates: [market])
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit, unit],
            openings: [base.opening], events: [expense, event])
        let result = try LifeCalculationEngine.bill(
            .init(
                source: .init(context: context, ledger: ledger), bill: bill,
                parties: .init(participants: [guest]), shares: [share], settlements: [settlement]),
            currentReadBasis: base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("80"))))
    }

    @Test func habitRejectsForeignRecurrenceWithSameIdentity() throws {
        let base = try FinancialEngineFixture()
        let foreign = try RecordMetadata(spaceID: SpaceID(), createdAt: base.metadata.createdAt)
        let terms = try RecurrenceTerms(
            metadata: foreign, effective: .init(start: base.day, end: base.day),
            settings: .init(schedule: .daily(every: 1), clock: .init(timeZoneIdentifier: "UTC")))
        let recurrence = try RecurrenceRule(
            metadata: foreign, name: "Foreign recurrence",
            terms: [.init(spaceID: foreign.spaceID, id: terms.id)])
        let habit = try HabitRule(
            metadata: base.metadata, name: "Synthetic habit",
            recurrence: .init(spaceID: base.metadata.spaceID, id: recurrence.id))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = HabitCalculationRead(
            source: try .init(context: context, ledger: base.book), rule: habit,
            schedule: .init(rule: recurrence, terms: [.init(terms: terms, anchor: base.day)]),
            history: .init(period: try .init(start: base.day, end: base.day), occurrences: []))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try LifeCalculationEngine.habit(read, currentReadBasis: base.basis)
        }
    }

    @Test func habitRejectsRemovedRecurrence() throws {
        let base = try FinancialEngineFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: base.metadata.spaceID, createdAt: base.metadata.createdAt,
            state: .trashed(removedAt: base.metadata.createdAt))
        let terms = try RecurrenceTerms(
            metadata: base.metadata, effective: .init(start: base.day, end: base.day),
            settings: .init(schedule: .daily(every: 1), clock: .init(timeZoneIdentifier: "UTC")))
        let recurrence = try RecurrenceRule(
            metadata: removed, name: "Removed recurrence",
            terms: [.init(spaceID: base.metadata.spaceID, id: terms.id)])
        let habit = try HabitRule(
            metadata: base.metadata, name: "Synthetic habit",
            recurrence: .init(spaceID: base.metadata.spaceID, id: recurrence.id))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = HabitCalculationRead(
            source: try .init(context: context, ledger: base.book), rule: habit,
            schedule: .init(rule: recurrence, terms: [.init(terms: terms, anchor: base.day)]),
            history: .init(period: try .init(start: base.day, end: base.day), occurrences: []))
        #expect(throws: DomainValidationError.missingReference("effective habit recurrence")) {
            try LifeCalculationEngine.habit(read, currentReadBasis: base.basis)
        }
    }

    @Test(arguments: [false, true])
    func futureBillClaimsCannotExceedOneActual(_ overClaim: Bool) throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let expense = try base.expense("100")
        let future = try base.day.adding(days: 1)
        let repayment = try fixture.event(.debtPrincipal, amount: "60", on: future)
        let bill = try SplitBill(
            metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: base.metadata.spaceID, id: #require(expense.components.first).id),
            total: Money("100", currency: .usd))
        let billRef = ScopedReference(spaceID: base.metadata.spaceID, id: bill.id)
        let guest = try BillParticipant(metadata: base.metadata, bill: billRef, name: "Guest")
        let share = try BillShare(
            metadata: base.metadata, bill: billRef,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: guest.id),
                amount: Money("100", currency: .usd), personal: false))
        let settlements = try (0..<(overClaim ? 2 : 1)).map { _ in
            try BillSettlement(
                metadata: base.metadata, share: .init(spaceID: base.metadata.spaceID, id: share.id), date: future,
                amount: Money("40", currency: .usd),
                kind: .received(.init(spaceID: base.metadata.spaceID, id: #require(repayment.components.first).id)))
        }
        let read = BillCalculationRead(
            source: try fixture.source([expense, repayment]), bill: bill,
            parties: .init(participants: [guest]), shares: [share], settlements: settlements)
        if overClaim {
            #expect(throws: DomainValidationError.outOfRange("bill actual coverage")) {
                try LifeCalculationEngine.bill(read, currentReadBasis: base.basis)
            }
        } else {
            let result = try LifeCalculationEngine.bill(read, currentReadBasis: base.basis)
            #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("100"))))
        }
    }

    @Test func workRejectsRemovedForeignShiftBeforeCapture() throws {
        let base = try FinancialEngineFixture()
        let foreign = try RecordMetadata.fixture(
            spaceID: SpaceID(), createdAt: base.metadata.createdAt,
            state: .trashed(removedAt: base.metadata.createdAt))
        let job = try Job(metadata: base.metadata, name: "Synthetic work")
        let shift = try Shift(
            metadata: foreign, job: .init(spaceID: foreign.spaceID, id: job.id),
            terms: .init(spaceID: foreign.spaceID, id: EntityID<PayTerms>()),
            timing: .init(startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 3600)))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = WorkPayRead(
            context: context, job: job, terms: [], entries: [try .init(shift: shift, financialDate: base.day)])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try LifeCalculationEngine.work(read, currentReadBasis: base.basis)
        }
    }
}
