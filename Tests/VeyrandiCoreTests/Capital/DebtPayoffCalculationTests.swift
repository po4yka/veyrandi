import Foundation
import Testing
import VeyrandiCore

struct DebtPayoffCalculationTests {
    @Test func alreadyPaidDebtDoesNotRequireAnotherBudget() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(name: "Closed", direction: .owed, principal: Money("0", currency: .usd)))
        let input = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(), policy: DebtCalculationPolicy(accrual: .interestFree))
        let request = try DebtPayoffRequest(
            loans: [DebtPayoffLoan(input: input, minimum: Money("10", currency: .usd))],
            dates: [CapitalCalculationFixture.date(2)], budgets: [:])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.gaps.isEmpty)
        #expect(result.value?.completed == true)
    }
}

extension DebtPayoffCalculationTests {
    @Test func payoffUsesNamedSegmentDayCount() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("1000", currency: .usd)))
        let start = try CapitalCalculationFixture.date(29)
        let end = try CapitalCalculationFixture.date(31)
        let term = try DebtTerms(
            metadata: metadata, debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            effective: FinancialDateRange(start: start, end: end), annualRate: ExactDecimal("0.36"))
        let input = try DebtCalculationInput(
            debt: debt, opened: start, records: DebtCalculationRecords(terms: [term]),
            policy: DebtCalculationPolicy(dayCount: .thirty360ISDA))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))
        let request = try DebtPayoffRequest(loans: [loan], dates: [end], budgets: [end: Money("0", currency: .usd)])
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: start)
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        let reference = ScopedReference(spaceID: metadata.spaceID, id: debt.id)
        #expect(result.value?.remaining[reference] == (try Money("1002", currency: .usd)))
    }
}

extension DebtPayoffCalculationTests {
    @Test func acceptedFutureWaiverReplacesPlannedPayment() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("100", currency: .usd)))
        let date = try CapitalCalculationFixture.date(2)
        let waiver = try DebtSettlement(
            metadata: metadata, debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            kind: .waiver,
            amounts: DebtSettlementAmounts(
                principal: Money("100", currency: .usd),
                interest: Money("0", currency: .usd), fees: Money("0", currency: .usd)))
        let input = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            records: DebtCalculationRecords(settlements: [DatedDebtSettlement(waiver, date: date)]),
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("10", currency: .usd))
        let request = try DebtPayoffRequest(loans: [loan], dates: [date], budgets: [date: Money("0", currency: .usd)])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value?.completed == true)
        #expect(result.gaps.isEmpty)
        #expect(result.value?.payments.isEmpty == true)
    }
}

extension DebtPayoffCalculationTests {
    @Test func subMinorDebtCannotBecomeCompletedThroughDisplayRounding() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Small", direction: .owed,
                principal: Money("1.00", currency: .usd)))
        let reference = ScopedReference(spaceID: metadata.spaceID, id: debt.id)
        let start = try CapitalCalculationFixture.date()
        let date = try CapitalCalculationFixture.date(5)
        let term = try DebtTerms(
            metadata: metadata, debt: reference,
            effective: FinancialDateRange(start: start, end: date), annualRate: ExactDecimal("0.365"))
        let waiver = try DebtSettlement(
            metadata: metadata, debt: reference, kind: .waiver,
            amounts: DebtSettlementAmounts(
                principal: Money("1.00", currency: .usd),
                interest: Money("0", currency: .usd), fees: Money("0", currency: .usd)))
        let input = try DebtCalculationInput(
            debt: debt, opened: start,
            records: DebtCalculationRecords(terms: [term], settlements: [DatedDebtSettlement(waiver, date: date)]))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))
        let request = try DebtPayoffRequest(loans: [loan], dates: [date], budgets: [date: Money("0", currency: .usd)])
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: start)
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value?.completed == false)
    }
}

extension DebtPayoffCalculationTests {
    @Test func commonBudgetPaysMixedCurrencyLoansWithCapturedFX() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let start = try CapitalCalculationFixture.date()
        let date = try CapitalCalculationFixture.date(2)
        let first = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "USD", direction: .owed,
                principal: Money("100", currency: .usd)))
        let second = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "EUR", direction: .owed,
                principal: Money("10", currency: .eur)))
        let firstInput = try DebtCalculationInput(
            debt: first, opened: start, policy: DebtCalculationPolicy(accrual: .interestFree))
        let secondInput = try DebtCalculationInput(
            debt: second, opened: start, policy: DebtCalculationPolicy(accrual: .interestFree))
        let firstRef = ScopedReference(spaceID: metadata.spaceID, id: first.id)
        let secondRef = ScopedReference(spaceID: metadata.spaceID, id: second.id)
        let request = try DebtPayoffRequest(
            loans: [
                DebtPayoffLoan(input: firstInput, minimum: Money("0", currency: .usd)),
                DebtPayoffLoan(input: secondInput, minimum: Money("5", currency: .eur)),
            ], dates: [date], budgets: [date: Money("20", currency: .usd)], strategy: .priority([secondRef, firstRef]))
        let base = try CapitalCalculationFixture.context(metadata: metadata, cutoff: start)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: RateProvenance(source: "manual", date: start, manualOverride: true))
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: start, reportingCurrency: .usd, rates: [rate])
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value?.remaining[secondRef] == (try Money("0", currency: .eur)))
        #expect(result.value?.remaining[firstRef] == (try Money("100", currency: .usd)))
    }
}

extension DebtPayoffCalculationTests {
    @Test func strategiesMinimumsPausesAndFeesUseDatedBoundaries() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let start = try CapitalCalculationFixture.date()
        let date = try CapitalCalculationFixture.date(2)
        let first = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "High", direction: .owed,
                principal: Money("100", currency: .usd)))
        let second = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Small", direction: .owed,
                principal: Money("50", currency: .usd)))
        let firstRef = ScopedReference(spaceID: metadata.spaceID, id: first.id)
        let secondRef = ScopedReference(spaceID: metadata.spaceID, id: second.id)
        let firstTerm = try DebtTerms(
            metadata: metadata, debt: firstRef,
            effective: FinancialDateRange(start: start, end: date), annualRate: ExactDecimal("0.2"))
        let secondTerm = try DebtTerms(
            metadata: metadata, debt: secondRef,
            effective: FinancialDateRange(start: start, end: date), annualRate: ExactDecimal("0.1"))
        let firstInput = try DebtCalculationInput(
            debt: first, opened: start, records: DebtCalculationRecords(terms: [firstTerm]))
        let secondInput = try DebtCalculationInput(
            debt: second, opened: start, records: DebtCalculationRecords(terms: [secondTerm]))
        let loans = try [
            DebtPayoffLoan(input: firstInput, minimum: Money("10", currency: .usd)),
            DebtPayoffLoan(input: secondInput, minimum: Money("10", currency: .usd)),
        ]
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: start)
        let avalanche = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(
                loans: loans, dates: [date],
                budgets: [date: Money("50", currency: .usd)]), context: context, currentBasis: context.basis)
        let snowball = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(
                loans: loans, dates: [date],
                budgets: [date: Money("50", currency: .usd)], strategy: .snowball), context: context,
            currentBasis: context.basis)
        #expect(avalanche.value?.remaining[firstRef] == (try Money("60.05", currency: .usd)))
        #expect(snowball.value?.remaining[secondRef] == (try Money("10.01", currency: .usd)))
        let infeasible = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(
                loans: loans, dates: [date],
                budgets: [date: Money("19", currency: .usd)]), context: context, currentBasis: context.basis)
        #expect(infeasible.value?.payments.isEmpty == true)
        #expect(infeasible.gaps == ["infeasible minimum payments"])
        let pause = try FinancialDateRange(start: date, end: date)
        let paused = try DebtPayoffLoan(input: firstInput, minimum: Money("10", currency: .usd), pauses: [pause])
        let run = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(
                loans: [paused, loans[1]], dates: [date],
                budgets: [date: Money("50", currency: .usd)]), context: context, currentBasis: context.basis)
        #expect(run.value?.negativeAmortization.contains(firstRef) == true)
        #expect(run.value?.remaining[firstRef] == (try Money("100.05", currency: .usd)))
    }
}

extension DebtPayoffCalculationTests {
    @Test func zeroPrincipalDoesNotHideExplicitFutureFee() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Fee", direction: .owed,
                principal: Money("0", currency: .usd)))
        let date = try CapitalCalculationFixture.date(2)
        let input = try DebtCalculationInput(debt: debt, opened: CapitalCalculationFixture.date())
        let loan = try DebtPayoffLoan(
            input: input, minimum: Money("0", currency: .usd),
            feesByDate: [date: Money("5", currency: .usd)])
        let request = try DebtPayoffRequest(loans: [loan], dates: [date], budgets: [date: Money("0", currency: .usd)])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date())
        let result = try DebtPayoffEngine.evaluate(request, context: context, currentBasis: context.basis)
        #expect(result.value?.completed == false)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: debt.id)
        #expect(result.value?.remaining[ref] == (try Money("5", currency: .usd)))
    }
}

extension DebtPayoffCalculationTests {
    @Test func payoffAccrualRetainsSubMinorInterestAcrossPaymentDates() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let start = try CapitalCalculationFixture.date()
        let middle = try CapitalCalculationFixture.date(6)
        let end = try CapitalCalculationFixture.date(11)
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(name: "Exact", direction: .owed, principal: Money("1", currency: .usd)))
        let reference = ScopedReference(spaceID: metadata.spaceID, id: debt.id)
        let term = try DebtTerms(
            metadata: metadata, debt: reference,
            effective: FinancialDateRange(start: start, end: end), annualRate: ExactDecimal("0.365"))
        let input = try DebtCalculationInput(
            debt: debt, opened: start, records: DebtCalculationRecords(terms: [term]))
        let loan = try DebtPayoffLoan(input: input, minimum: Money("0", currency: .usd))
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: start)
        let zero = try Money("0", currency: .usd)
        let whole = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(loans: [loan], dates: [end], budgets: [end: zero]),
            context: context, currentBasis: context.basis)
        let split = try DebtPayoffEngine.evaluate(
            DebtPayoffRequest(loans: [loan], dates: [middle, end], budgets: [middle: zero, end: zero]),
            context: context, currentBasis: context.basis)
        #expect(split.value?.remainingExact[reference] == whole.value?.remainingExact[reference])
        #expect(split.value?.remainingExact[reference]?.value == (try ExactRational(ExactDecimal("1.01"))))
    }
}
