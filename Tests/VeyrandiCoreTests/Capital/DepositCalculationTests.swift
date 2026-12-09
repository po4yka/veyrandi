import Foundation
import Testing
import VeyrandiCore

struct DepositCalculationTests {
    @Test func depositFlowOutsideAgreementIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let flow = try DepositCashFlow(date: CapitalCalculationFixture.date(3), money: Money("10", currency: .usd))
        #expect(throws: DomainValidationError.self) {
            try DepositCalculationInput(
                agreement: agreement, opened: CapitalCalculationFixture.date(),
                maturity: CapitalCalculationFixture.date(2), terms: [], cashFlows: [flow])
        }
    }
}

extension DepositCalculationTests {
    @Test func simpleDepositUsesActualDaysAndUserTax() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date(year: 2025)
        let end = try CapitalCalculationFixture.date()
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: end),
            policy: DepositPolicy(annualRate: ExactDecimal("0.10"), userTaxRate: ExactDecimal("0.10")))
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: end, terms: [term])
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.grossInterest.value == ExactRational(try ExactDecimal("100")))
        #expect(result.value?.userTax.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.terminal.value == ExactRational(try ExactDecimal("1090")))
        #expect(agreement.receivedInterest.isEmpty)
        #expect(result.context.inputs.count == 2)
    }
    @Test func quarterlyCapitalizationAndFlowBoundariesAreExact() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date(year: 2025)
        let end = try CapitalCalculationFixture.date()
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: end),
            policy: DepositPolicy(
                annualRate: ExactDecimal("0.12"),
                interest: .compound(capitalization: .monthly(every: 3, day: 1)), dayCount: .thirtyE360))
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: end)
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: end, terms: [term])
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.terminal.value == ExactRational(try ExactDecimal("1125.5089")))
        let daily = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(
                start: CapitalCalculationFixture.date(), end: CapitalCalculationFixture.date(3)),
            policy: DepositPolicy(annualRate: ExactDecimal("0.365")))
        let flowed = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(),
            maturity: CapitalCalculationFixture.date(3), terms: [daily],
            cashFlows: [
                DepositCashFlow(date: CapitalCalculationFixture.date(2), money: Money("100", currency: .usd))
            ])
        let flowContext = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let flowResult = try DepositEngine.evaluate(flowed, context: flowContext, currentBasis: flowContext.basis)
        #expect(flowResult.value?.terminal.value == ExactRational(try ExactDecimal("1102.1")))
    }
    @Test func earlyCloseReplacementAndFeeRemainScenarios() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata,
            accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let start = try CapitalCalculationFixture.date()
        let maturity = try CapitalCalculationFixture.date(10)
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"),
            earlyWithdrawal: .replacementAnnualRate(ExactDecimal("0.0365")))
        let term = try DepositTerms(
            metadata: metadata,
            agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: start, end: maturity), policy: policy)
        let input = try DepositCalculationInput(agreement: agreement, opened: start, maturity: maturity, terms: [term])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis, closeEarly: true)
        #expect(result.value?.grossInterest.value == ExactRational(try ExactDecimal("0.2")))
        #expect(agreement.principal == (try Money("1000", currency: .usd)))
    }
}

extension DepositCalculationTests {
    @Test func depositOpenedAfterTheCutoffReturnsANotYetOpenGap() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let input = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(10),
            maturity: CapitalCalculationFixture.date(1, month: 6), terms: [])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(5))
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["deposit not yet open: \(agreement.id.rawValue.uuidString)"])
    }

    @Test func depositElapsedDayHorizonStillFails() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let agreement = try DepositAgreement(
            metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let input = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(),
            maturity: CapitalCalculationFixture.date(1, month: 1, year: 2130), terms: [])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(1, month: 1, year: 2130))
        #expect(throws: DomainValidationError.outOfRange("deposit horizon")) {
            try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        }
    }
}

extension DepositCalculationTests {
    @Test func trashedDepositWithOverlappingTermsReturnsTheInactiveGap() throws {
        let space = SpaceID()
        let agreement = try DepositAgreement(
            metadata: RecordMetadata.fixture(
                spaceID: space, state: .trashed(removedAt: Date().addingTimeInterval(3600))),
            accountUnit: ScopedReference(spaceID: space, id: EntityID()), principal: Money("1000", currency: .usd))
        let terms = try [(1, 20, 1), (10, 28, 2)].map { start, end, endMonth in
            try DepositTerms(
                metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
                agreement: ScopedReference(spaceID: space, id: agreement.id),
                effective: FinancialDateRange(
                    start: CapitalCalculationFixture.date(start),
                    end: CapitalCalculationFixture.date(end, month: endMonth)),
                policy: DepositPolicy(annualRate: ExactDecimal("0.10")))
        }
        let input = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(),
            maturity: CapitalCalculationFixture.date(1, month: 6), terms: terms)
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(30))
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["inactive deposit: \(agreement.id.rawValue.uuidString)"])
    }

    @Test func eachInactiveDepositNamesItsOwnGap() throws {
        let space = SpaceID()
        let context = try CapitalCalculationFixture.context(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            cutoff: CapitalCalculationFixture.date(30))
        var gaps: Set<String> = []
        var ids: [EntityID<DepositAgreement>] = []
        for _ in 0..<2 {
            let agreement = try DepositAgreement(
                metadata: RecordMetadata.fixture(
                    spaceID: space, state: .trashed(removedAt: Date().addingTimeInterval(3600))),
                accountUnit: ScopedReference(spaceID: space, id: EntityID()), principal: Money("1000", currency: .usd))
            let input = try DepositCalculationInput(
                agreement: agreement, opened: CapitalCalculationFixture.date(),
                maturity: CapitalCalculationFixture.date(1, month: 6), terms: [])
            let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
            gaps.formUnion(result.gaps)
            ids.append(agreement.id)
        }
        #expect(gaps == Set(ids.map { "inactive deposit: \($0.rawValue.uuidString)" }))
        #expect(gaps.count == 2)
    }

    @Test func inactiveDepositStillFailsScopeChecks() throws {
        let space = SpaceID()
        let other = SpaceID()
        let agreement = try DepositAgreement(
            metadata: RecordMetadata.fixture(
                spaceID: space, state: .trashed(removedAt: Date().addingTimeInterval(3600))),
            accountUnit: ScopedReference(spaceID: space, id: EntityID()), principal: Money("1000", currency: .usd))
        let foreign = try DepositTerms(
            metadata: RecordMetadata(spaceID: other, createdAt: Date(timeIntervalSince1970: 0)),
            agreement: ScopedReference(spaceID: other, id: agreement.id),
            effective: FinancialDateRange(
                start: CapitalCalculationFixture.date(), end: CapitalCalculationFixture.date(20)),
            policy: DepositPolicy(annualRate: ExactDecimal("0.10")))
        let input = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(),
            maturity: CapitalCalculationFixture.date(1, month: 6), terms: [foreign])
        let context = try CapitalCalculationFixture.context(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            cutoff: CapitalCalculationFixture.date(30))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        }
    }
}
