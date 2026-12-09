import Foundation
import Testing
import VeyrandiCore

struct DebtCalculationTests {
    @Test func missingDebtRatesCannotAssertZeroInterest() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("100", currency: .usd)))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let input = try DebtCalculationInput(debt: debt, opened: CapitalCalculationFixture.date())
        #expect(throws: DomainValidationError.missingReference("debt rate interval")) {
            try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        }
    }
}

extension DebtCalculationTests {
    @Test func namedThirty360AccruesOneEconomicSegment() throws {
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
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let result = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.interest.value == ExactRational(try ExactDecimal("2")))
    }
}

extension DebtCalculationTests {
    @Test func principalPaymentKeepsOverpaymentSeparateAndCapturesInputs() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("100", currency: .usd)))
        let first = try CapitalCalculationFixture.debtEvent(
            metadata, amount: "70", on: CapitalCalculationFixture.date(2))
        let second = try CapitalCalculationFixture.debtEvent(
            metadata, amount: "40", on: CapitalCalculationFixture.date(3))
        let records = try DebtCalculationRecords(
            settlements: [
                CapitalCalculationFixture.payment(metadata, debt: debt, event: first, amount: "70"),
                CapitalCalculationFixture.payment(metadata, debt: debt, event: second, amount: "40"),
            ], events: [first, second])
        let input = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(), records: records,
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let result = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.principal.value == .zero)
        #expect(result.value?.overpayment.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.paid.value == ExactRational(try ExactDecimal("110")))
        let captured = Set(result.context.inputs.map(\.reference))
        let space = metadata.spaceID
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: space, id: debt.id))))
        for payment in records.settlements {
            #expect(captured.contains(EntityPointer(ScopedReference(spaceID: space, id: payment.settlement.id))))
        }
        for event in [first, second] {
            #expect(captured.contains(EntityPointer(ScopedReference(spaceID: space, id: event.id))))
            #expect(captured.contains(EntityPointer(ScopedReference(spaceID: space, id: event.components[0].id))))
        }
        #expect(result.value?.input == input)
    }
    @Test func twoDebtsCannotSpendMoreThanTheSharedEventComponent() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let first = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "One", direction: .owed,
                principal: Money("100", currency: .usd)))
        let second = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Two", direction: .owed,
                principal: Money("100", currency: .usd)))
        let event = try CapitalCalculationFixture.debtEvent(
            metadata, amount: "100", on: CapitalCalculationFixture.date(2))
        let inputs = try [first, second].map { debt in
            let payment = try CapitalCalculationFixture.payment(metadata, debt: debt, event: event, amount: "60")
            return try DebtCalculationInput(
                debt: debt, opened: CapitalCalculationFixture.date(),
                records: DebtCalculationRecords(settlements: [payment], events: [event]),
                policy: DebtCalculationPolicy(accrual: .interestFree))
        }
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        for input in inputs { _ = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis) }
        #expect(throws: DomainValidationError.outOfRange("global debt settlement cap")) {
            try DebtEngine.evaluatePortfolio(inputs, context: context, currentBasis: context.basis)
        }
    }

    @Test func aPaymentWithIncomingCashOnAnOwedDebtFailsOnItsDirection() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "One", direction: .owed,
                principal: Money("100", currency: .usd)))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let incoming = try CapitalCalculationFixture.debtEvent(
            metadata, amount: "60",
            on: CapitalCalculationFixture.date(2), outgoing: false)
        let wrongPayment = try CapitalCalculationFixture.payment(metadata, debt: debt, event: incoming, amount: "60")
        let wrong = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            records: DebtCalculationRecords(settlements: [wrongPayment], events: [incoming]),
            policy: DebtCalculationPolicy(accrual: .interestFree))
        #expect(throws: DomainValidationError.invalidValue("debt settlement direction")) {
            try DebtEngine.evaluate(wrong, context: context, currentBasis: context.basis)
        }
    }
}

extension DebtCalculationTests {
    @Test func excessWriteOffCannotCreateCashCredit() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("100", currency: .usd)))
        let settlement = try DebtSettlement(
            metadata: metadata,
            debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id), kind: .writeOff,
            amounts: DebtSettlementAmounts(
                principal: Money("110", currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd)))
        let input = try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            records: DebtCalculationRecords(settlements: [
                DatedDebtSettlement(settlement, date: CapitalCalculationFixture.date(2))
            ]),
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        #expect(throws: DomainValidationError.self) {
            try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        }
    }
}

extension DebtCalculationTests {
    @Test func mixedPaymentPartsKeepPrincipalInterestAndFeesClassified() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let start = try CapitalCalculationFixture.date(year: 2025)
        let end = try CapitalCalculationFixture.date()
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Loan", direction: .owed,
                principal: Money("100", currency: .usd)))
        let account = try Account(metadata: metadata, name: "Bank", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata,
            account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        let principal = try EventComponent(
            metadata: metadata, purpose: .debtPrincipal, amount: Money("100", currency: .usd))
        let interest = try EventComponent(metadata: metadata, purpose: .interest, amount: Money("3", currency: .usd))
        let fee = try EventComponent(metadata: metadata, purpose: .fee, amount: Money("2", currency: .usd))
        let components = [principal, interest, fee]
        let movements = try components.map { component in
            try AccountMovement(
                metadata: metadata, component: ScopedReference(spaceID: metadata.spaceID, id: component.id),
                unit: unit, amount: component.amount.negated())
        }
        let event = try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: end, recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: components, movements: movements))
        let settlement = try DebtSettlement(
            metadata: metadata,
            debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            kind: .payment(ScopedReference(spaceID: metadata.spaceID, id: principal.id)),
            amounts: DebtSettlementAmounts(
                principal: principal.amount, interest: interest.amount,
                fees: fee.amount, actualMoney: Money("105", currency: .usd)))
        let parts = try components.map { component in
            try DebtActualPart(
                component: ScopedReference(spaceID: metadata.spaceID, id: component.id),
                actualMoney: component.amount)
        }
        let term = try DebtTerms(
            metadata: metadata, debt: settlement.debt,
            effective: FinancialDateRange(start: start, end: end), annualRate: ExactDecimal("0.03"))
        let dated = DatedDebtSettlement(settlement, date: end, actualParts: parts)
        let input = try DebtCalculationInput(
            debt: debt, opened: start,
            records: DebtCalculationRecords(terms: [term], settlements: [dated], events: [event]),
            policy: DebtCalculationPolicy(initialFees: fee.amount))
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let result = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.principal.value == .zero)
        #expect(result.value?.interest.value == .zero)
        #expect(result.value?.fees.value == .zero)
        #expect(result.value?.paid.value == ExactRational(try ExactDecimal("105")))
    }
}
