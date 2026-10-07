import Foundation
import Testing
import VeyrandiCore

@Suite struct LifeWorkTests {
    @Test func hourlyOvertimeAndUserDeductionRemainExact() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let job = try Job(metadata: base.metadata, name: "Synthetic work")
        let terms = try PayTerms(
            metadata: base.metadata, job: .init(spaceID: base.metadata.spaceID, id: job.id),
            effective: FinancialDateRange(start: base.day, end: base.day),
            definition: PayDefinition(
                basis: .hourly(Money("10", currency: .usd)),
                adjustments: PayAdjustments(
                    overtimeMultiplier: ExactDecimal("1.5"), userDeductionRate: ExactDecimal("0.1"))))
        let shift = try Shift(
            metadata: base.metadata, job: .init(spaceID: base.metadata.spaceID, id: job.id),
            terms: .init(spaceID: base.metadata.spaceID, id: terms.id),
            timing: ShiftTiming(startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 28800)))
        let entry = try WorkPayEntry(shift: shift, financialDate: base.day, overtimeSeconds: ExactDecimal("7200"))
        let read = WorkPayRead(context: context, job: job, terms: [terms], entries: [entry])
        let totals = try #require(try LifeCalculationEngine.work(read, currentReadBasis: base.basis).value)
        #expect(totals.gross.value == (try ExactRational(ExactDecimal("90"))))
        #expect(totals.net.value == (try ExactRational(ExactDecimal("81"))))
        #expect(totals.paidHours == (try ExactRational(ExactDecimal("8"))))
    }
}

extension LifeWorkTests {
    @Test func fixedAndPiecePayUseExplicitQuantities() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let job = try Job(metadata: base.metadata, name: "Synthetic work")
        let samples: [(PayBasis, (pieces: ExactDecimal, periods: ExactDecimal), String)] = [
            (.fixed(try Money("100", currency: .usd)), (.zero, try ExactDecimal("2")), "200"),
            (
                .piece(try Money("3", currency: .usd), unitName: "Synthetic item"), (try ExactDecimal("2.5"), .zero),
                "7.5"
            ),
        ]
        for (basis, quantities, expected) in samples {
            let terms = try PayTerms(
                metadata: base.metadata, job: .init(spaceID: base.metadata.spaceID, id: job.id),
                effective: .init(start: base.day, end: base.day), definition: .init(basis: basis, adjustments: .init()))
            let shift = try Shift(
                metadata: base.metadata, job: terms.job, terms: .init(spaceID: base.metadata.spaceID, id: terms.id),
                timing: .init(
                    startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 21600),
                    unpaidBreakSeconds: 3600))
            let entry = try WorkPayEntry(
                shift: shift, financialDate: base.day, pieces: quantities.pieces, fixedPeriods: quantities.periods)
            let read = WorkPayRead(context: context, job: job, terms: [terms], entries: [entry])
            let value = try #require(try LifeCalculationEngine.work(read, currentReadBasis: base.basis).value)
            #expect(value.gross.value == (try ExactRational(ExactDecimal(expected))))
            #expect(value.paidHours == (try ExactRational(ExactDecimal("5"))))
            #expect(value.read == read)
        }
    }
    @Test func missingRateCannotPublishAnExactZeroPay() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let job = try Job(metadata: base.metadata, name: "Synthetic work")
        let terms = try PayTerms(
            metadata: base.metadata, job: .init(spaceID: base.metadata.spaceID, id: job.id),
            effective: .init(start: base.day, end: base.day),
            definition: .init(basis: .hourly(Money("10", currency: .eur)), adjustments: .init()))
        let shift = try Shift(
            metadata: base.metadata, job: terms.job, terms: .init(spaceID: base.metadata.spaceID, id: terms.id),
            timing: .init(startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 3600)))
        let read = WorkPayRead(
            context: context, job: job, terms: [terms], entries: [try .init(shift: shift, financialDate: base.day)])
        let result = try LifeCalculationEngine.work(read, currentReadBasis: base.basis)
        #expect(!result.gaps.isEmpty)
        #expect(result.value?.paidHours == .one)
        let projection = try FinancialCalculationResult(
            context: result.context, formula: result.formula,
            value: result.value?.gross, gaps: result.gaps
        ).inputValue(name: "pay", currentReadBasis: base.basis)
        if case .missing = projection {} else { Issue.record("Missing work FX must stay missing") }
    }
}
