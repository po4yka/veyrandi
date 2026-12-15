import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Repeating payment commands")
struct RepeatingPaymentCommandTests {
    private struct Scenario {
        let finance: FinancialEngineFixture
        let instant = Date(timeIntervalSince1970: 1_790_812_800)
        let terms: RecurrenceTerms
        let rule: RecurrenceRule
        let payment: RepeatingPayment

        init(direction: ObligationDirection = .payable) throws {
            finance = try FinancialEngineFixture()
            let space = finance.metadata.spaceID
            let period = try FinancialDateRange(
                start: finance.day, end: FinancialDate(year: 2027, month: 9, day: 30))
            terms = try RecurrenceTerms(
                metadata: finance.metadata, effective: period,
                settings: .init(schedule: .monthly(every: 1, day: 1), clock: .init(timeZoneIdentifier: "UTC")))
            rule = try RecurrenceRule(
                metadata: finance.metadata, name: "Rent", terms: [.init(spaceID: space, id: terms.id)])
            payment = try RepeatingPayment(
                metadata: finance.metadata, direction: direction, rule: .init(spaceID: space, id: rule.id))
        }

        var space: SpaceID { finance.metadata.spaceID }
        var november: FinancialDate { get throws { try FinancialDate(year: 2026, month: 11, day: 1) } }

        func usd(_ amount: String) throws -> Money { try Money(amount, currency: .usd) }

        func occurrence(_ slot: FinancialDate, _ outcome: OccurrenceOutcome) throws -> Occurrence {
            try Occurrence(
                metadata: finance.metadata,
                key: .init(
                    rule: .init(spaceID: space, id: rule.id), terms: .init(spaceID: space, id: terms.id), slot: slot),
                outcome: outcome)
        }

        func obligation(_ due: Money) throws -> Obligation {
            try Obligation(
                metadata: finance.metadata, terms: .init(direction: payment.direction, due: due, dueDate: finance.day))
        }

        func link(
            _ obligation: Obligation, _ event: LedgerEvent, _ amounts: CoverageAmounts, order: TimeInterval = 0
        ) throws -> PaidCoverage {
            try PaidCoverage(
                metadata: RecordMetadata.fixture(
                    spaceID: space, createdAt: finance.metadata.createdAt.addingTimeInterval(order)),
                obligation: .init(spaceID: space, id: obligation.id),
                actualComponent: .init(spaceID: space, id: event.components[0].id), amounts: amounts)
        }

        func plan(
            amount: Money? = nil, occurrences: [Occurrence] = [], obligations: [Obligation] = [],
            coverage: [PaidCoverage] = []
        ) throws -> RepeatingPaymentPlan {
            let paymentTerms = try RepeatingPaymentTerms(
                recurrence: .init(terms: terms, anchor: terms.effective.start), amount: amount ?? usd("100"),
                isEstimate: false, account: finance.reference, category: nil, note: nil)
            return try RepeatingPaymentPlan(
                payment: payment, rule: rule, terms: [paymentTerms], occurrences: occurrences,
                obligations: obligations, coverage: coverage)
        }

        func stored(in book: LedgerBook) throws -> RepeatingPaymentPlan {
            try #require(book.planning.repeatingPayments.first { $0.payment.id == payment.id })
        }

        func extended(
            in book: LedgerBook, occurrences: [Occurrence] = [], coverage: [PaidCoverage] = []
        ) throws -> RepeatingPaymentPlan {
            let plan = try stored(in: book)
            return try RepeatingPaymentPlan(
                payment: plan.payment, rule: plan.rule, terms: plan.terms, overrides: plan.overrides,
                occurrences: plan.occurrences + occurrences, obligations: plan.obligations,
                coverage: plan.coverage + coverage)
        }

        func apply(
            _ operations: [LedgerCommandOperation], to book: LedgerBook? = nil, changing events: [LedgerEvent] = [],
            digest: String
        ) throws -> LedgerBook {
            var expected: [ExpectedLedgerRevision] = []
            if let book {
                let changesPayment = operations.contains { if case .repeatingPayment = $0 { true } else { false } }
                if changesPayment, let stored = try? stored(in: book) {
                    expected.append(
                        .init(
                            target: .repeatingPayment(.init(spaceID: space, id: payment.id)),
                            revision: stored.payment.metadata.revision))
                }
                for event in events {
                    let stored = try #require(book.events.first { $0.id == event.id })
                    expected.append(
                        .init(target: .event(.init(spaceID: space, id: event.id)), revision: stored.metadata.revision))
                }
            }
            let command = try LedgerCommand(
                identity: .init(payloadDigest: digest, expectedRevisions: expected), operations: operations,
                authorDeviceID: UUID())
            return try (book ?? finance.book).applying(command, at: instant).book
        }
    }

    @Test("The terms amount uses the currency of the paying account unit")
    func termsCurrencyMustMatchTheAccountUnit() throws {
        let scenario = try Scenario()
        let foreign = try scenario.plan(amount: Money("100", currency: .eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try scenario.apply([.repeatingPayment(foreign)], digest: "foreign")
        }
        _ = try scenario.apply([.repeatingPayment(scenario.plan())], digest: "native")
    }

    @Test("The direction of a stored repeating payment cannot change, and an expense record cannot cover an income")
    func theDirectionDecidesTheRecordAndStays() throws {
        let scenario = try Scenario(direction: .receivable)
        let income = try scenario.plan()
        let stored = try scenario.apply([.repeatingPayment(income)], digest: "income")
        let payment = try RepeatingPayment(
            id: income.payment.id, metadata: scenario.stored(in: stored).payment.metadata, direction: .payable,
            rule: income.payment.rule)
        let turned = try RepeatingPaymentPlan(payment: payment, rule: income.rule, terms: income.terms)
        #expect(throws: DomainValidationError.invalidState("retained repeating payment identities")) {
            try scenario.apply([.repeatingPayment(turned)], to: stored, digest: "turned")
        }
        let event = try scenario.finance.expense("100")
        let obligation = try scenario.obligation(scenario.usd("100"))
        let due = try scenario.occurrence(
            scenario.finance.day, .obligation(.init(spaceID: scenario.space, id: obligation.id)))
        let link = try scenario.link(
            obligation, event,
            CoverageAmounts(obligationMoney: scenario.usd("100"), actualMoney: scenario.usd("100")))
        let covered = try scenario.plan(occurrences: [due], obligations: [obligation], coverage: [link])
        #expect(throws: DomainValidationError.missingReference("repeating payment record")) {
            try scenario.apply([.event(event), .repeatingPayment(covered)], digest: "expense")
        }
        let approved = try scenario.occurrence(
            scenario.finance.day, .actual(.init(spaceID: scenario.space, id: event.id)))
        #expect(throws: DomainValidationError.missingReference("repeating payment record")) {
            try scenario.apply(
                [.event(event), .repeatingPayment(scenario.plan(occurrences: [approved]))], digest: "approved")
        }
    }

    @Test("A record that an occurrence saves in full cannot also pay a link")
    func anApprovedRecordCannotAlsoHoldALink() throws {
        let scenario = try Scenario()
        let event = try scenario.finance.expense("100")
        let obligation = try scenario.obligation(scenario.usd("100"))
        let due = try scenario.occurrence(
            scenario.finance.day, .obligation(.init(spaceID: scenario.space, id: obligation.id)))
        let link = try scenario.link(
            obligation, event,
            CoverageAmounts(obligationMoney: scenario.usd("60"), actualMoney: scenario.usd("60")))
        let linked = try scenario.apply(
            [
                .event(event),
                .repeatingPayment(
                    scenario.plan(occurrences: [due], obligations: [obligation], coverage: [link])),
            ], digest: "linked")
        let approved = try scenario.occurrence(
            scenario.november, .actual(.init(spaceID: scenario.space, id: event.id)))
        let both = try scenario.extended(in: linked, occurrences: [approved])
        #expect(throws: DomainValidationError.outOfRange("repeating payment record amount")) {
            try scenario.apply([.repeatingPayment(both)], to: linked, digest: "approved")
        }
    }

    @Test("A link that its corrected record pays in part counts in the obligation currency")
    func aPartPaidCrossCurrencyLinkCountsInTheObligationCurrency() throws {
        let scenario = try Scenario()
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: RateProvenance(source: "Synthetic", date: scenario.finance.day))
        let event = try scenario.finance.expense("50")
        let obligation = try scenario.obligation(Money("100", currency: .eur))
        let due = try scenario.occurrence(
            scenario.finance.day, .obligation(.init(spaceID: scenario.space, id: obligation.id)))
        let first = try scenario.link(
            obligation, event,
            CoverageAmounts(
                obligationMoney: Money("40", currency: .eur), actualMoney: scenario.usd("50"), exchangeRate: rate))
        let linked = try scenario.apply(
            [
                .event(event),
                .repeatingPayment(
                    scenario.plan(occurrences: [due], obligations: [obligation], coverage: [first])),
            ], digest: "linked")

        let component = try EventComponent(
            id: event.components[0].id, metadata: event.components[0].metadata, purpose: .expense,
            amount: scenario.usd("40"))
        let movement = try AccountMovement(
            id: event.movements[0].id, metadata: event.movements[0].metadata,
            component: .init(spaceID: scenario.space, id: component.id), unit: scenario.finance.unit,
            amount: scenario.usd("40").negated())
        let corrected = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: LedgerEventContent(components: [component], movements: [movement]))
        let smaller = try scenario.apply([.event(corrected)], to: linked, changing: [event], digest: "corrected")
        let paid = try RepeatingPaymentPlan.paidCoverage(
            in: smaller.planning.repeatingPayments, events: smaller.events)
        #expect(paid[first.id] == (try scenario.usd("40")))

        let extra = try scenario.finance.expense("10")
        let second = try scenario.link(
            obligation, extra,
            CoverageAmounts(
                obligationMoney: Money("8", currency: .eur), actualMoney: scenario.usd("10"), exchangeRate: rate),
            order: 1)
        let both = try scenario.extended(in: smaller, coverage: [second])
        _ = try scenario.apply([.event(extra), .repeatingPayment(both)], to: smaller, digest: "second")

        let large = try scenario.finance.expense("100")
        let tooMuch = try scenario.link(
            obligation, large,
            CoverageAmounts(
                obligationMoney: Money("80", currency: .eur), actualMoney: scenario.usd("100"), exchangeRate: rate),
            order: 1)
        let over = try scenario.extended(in: smaller, coverage: [tooMuch])
        #expect(throws: DomainValidationError.outOfRange("repeating payment coverage")) {
            try scenario.apply([.event(large), .repeatingPayment(over)], to: smaller, digest: "over")
        }
    }

    @Test("A restored cross-currency link points at the rate of the restored book")
    func restoredLinkRebindsItsRate() throws {
        let scenario = try Scenario()
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: RateProvenance(source: "Synthetic", date: scenario.finance.day))
        let event = try scenario.finance.expense("50")
        let obligation = try scenario.obligation(Money("100", currency: .eur))
        let due = try scenario.occurrence(
            scenario.finance.day, .obligation(.init(spaceID: scenario.space, id: obligation.id)))
        let link = try scenario.link(
            obligation, event,
            CoverageAmounts(
                obligationMoney: Money("40", currency: .eur), actualMoney: scenario.usd("50"), exchangeRate: rate))
        let book = try scenario.apply(
            [
                .event(event),
                .repeatingPayment(scenario.plan(occurrences: [due], obligations: [obligation], coverage: [link])),
            ], digest: "linked")
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        let coverage = try #require(restored.planning.repeatingPayments.first?.coverage.first)
        let restoredRate = try #require(coverage.amounts.exchangeRate)
        #expect(restoredRate.id != rate.id)
        #expect(restoredRate.pair == rate.pair && restoredRate.rate == rate.rate)
        #expect(restoredRate.provenance == rate.provenance)
    }

    @Test("A due amount cannot go below the amount that its links pay")
    func aDueAmountCannotGoBelowItsLinks() throws {
        let scenario = try Scenario()
        let event = try scenario.finance.expense("100")
        let obligation = try scenario.obligation(scenario.usd("100"))
        let due = try scenario.occurrence(
            scenario.finance.day, .obligation(.init(spaceID: scenario.space, id: obligation.id)))
        let link = try scenario.link(
            obligation, event,
            CoverageAmounts(obligationMoney: scenario.usd("60"), actualMoney: scenario.usd("60")))
        let linked = try scenario.apply(
            [
                .event(event),
                .repeatingPayment(
                    scenario.plan(occurrences: [due], obligations: [obligation], coverage: [link])),
            ], digest: "linked")
        func lowered(to amount: String) throws -> RepeatingPaymentPlan {
            let plan = try scenario.stored(in: linked)
            let obligations = try plan.obligations.map {
                try Obligation(
                    id: $0.id, metadata: $0.metadata,
                    terms: .init(direction: .payable, due: scenario.usd(amount), dueDate: scenario.finance.day))
            }
            return try RepeatingPaymentPlan(
                payment: plan.payment, rule: plan.rule, terms: plan.terms, overrides: plan.overrides,
                occurrences: plan.occurrences, obligations: obligations, coverage: plan.coverage)
        }
        #expect(throws: DomainValidationError.repeatingPaymentDueBelowLinks) {
            try scenario.apply([.repeatingPayment(lowered(to: "50"))], to: linked, digest: "below")
        }
        let exact = try scenario.apply([.repeatingPayment(lowered(to: "60"))], to: linked, digest: "exact")
        #expect(try scenario.stored(in: exact).obligations.first?.terms.due == (try scenario.usd("60")))
    }

    @Test("An override amount has the currency and the entry precision of its terms")
    func anOverrideAmountFollowsItsTerms() throws {
        let scenario = try Scenario()
        func plan(override amount: Money) throws -> RepeatingPaymentPlan {
            let base = try scenario.plan()
            let key = try OccurrenceKey(
                rule: .init(spaceID: scenario.space, id: scenario.rule.id),
                terms: .init(spaceID: scenario.space, id: scenario.terms.id), slot: scenario.november)
            return try RepeatingPaymentPlan(
                payment: base.payment, rule: base.rule, terms: base.terms,
                overrides: [CalendarOverride(key: key, amount: amount)])
        }
        #expect(throws: DomainValidationError.currencyMismatch) { try plan(override: Money("90", currency: .eur)) }
        #expect(throws: DomainValidationError.self) { try plan(override: Money("90.005", currency: .usd)) }
        #expect(try plan(override: scenario.usd("90")).overrides.first?.amount == (try scenario.usd("90")))
    }
}
