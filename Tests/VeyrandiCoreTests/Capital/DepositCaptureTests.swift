import Foundation
import Testing
import VeyrandiCore

/// Captured inputs of `DepositEngine.evaluate`: two evaluations that differ in a value share no inputs.
struct DepositCaptureTests {
    private struct Fixture {
        let metadata: RecordMetadata
        let agreementID = EntityID<DepositAgreement>()
        let termsID = EntityID<DepositTerms>()
        let unit: ScopedReference<AccountUnit>

        init() throws {
            metadata = try RecordMetadata(spaceID: SpaceID())
            unit = ScopedReference(spaceID: metadata.spaceID, id: EntityID())
        }

        func day(_ day: Int) throws -> FinancialDate { try CapitalCalculationFixture.date(day) }

        func captured(
            opened: Int = 1, policy: DepositPolicy? = nil, flows: [(day: Int, amount: String)] = [],
            closeEarly: Bool = false
        ) throws -> Set<CalculationInputRevision> {
            let agreement = try DepositAgreement(
                id: agreementID, metadata: metadata, accountUnit: unit, principal: Money("1000", currency: .usd))
            let maturity = try day(20)
            let terms = try DepositTerms(
                id: termsID, metadata: metadata, agreement: .init(spaceID: metadata.spaceID, id: agreementID),
                effective: FinancialDateRange(start: day(1), end: maturity),
                policy: policy ?? DepositPolicy(annualRate: ExactDecimal("0.10")))
            let input = try DepositCalculationInput(
                agreement: agreement, opened: day(opened), maturity: maturity, terms: [terms],
                cashFlows: flows.map { try DepositCashFlow(date: day($0.day), money: Money($0.amount, currency: .usd)) }
            )
            let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: day(10))
            return Set(
                try DepositEngine.evaluate(input, context: context, currentBasis: context.basis, closeEarly: closeEarly)
                    .context.inputs)
        }
    }

    @Test func capturedInputsDifferWhenAnyValueThatChangesTheResultDiffers() throws {
        let fixture = try Fixture()
        let base = try fixture.captured()
        func policy(
            rate: String = "0.10", dayCount: DepositDayCount = .actual365, tax: String = "0",
            early: EarlyWithdrawal = .allowed
        ) throws -> DepositPolicy {
            try DepositPolicy(
                annualRate: ExactDecimal(rate), dayCount: dayCount, userTaxRate: ExactDecimal(tax),
                earlyWithdrawal: early)
        }
        let variants: [(String, Set<CalculationInputRevision>)] = [
            ("opening date", try fixture.captured(opened: 2)),
            ("rate", try fixture.captured(policy: policy(rate: "0.11"))),
            ("day count", try fixture.captured(policy: policy(dayCount: .actual360))),
            ("user tax", try fixture.captured(policy: policy(tax: "0.1"))),
            (
                "compounding",
                try fixture.captured(
                    policy: DepositPolicy(
                        annualRate: ExactDecimal("0.10"), interest: .compound(capitalization: .daily(every: 1))))
            ),
            ("cash flow", try fixture.captured(flows: [(5, "10")])),
            (
                "early fee",
                try fixture.captured(policy: policy(early: .fee(Money("5", currency: .usd))), closeEarly: true)
            ),
            ("close early", try fixture.captured(closeEarly: true)),
        ]
        for (name, variant) in variants { #expect(variant != base, "\(name) is not captured") }
        let flow = try fixture.captured(flows: [(5, "10")])
        #expect(try fixture.captured(flows: [(6, "10")]) != flow)
        #expect(try fixture.captured(flows: [(5, "11")]) != flow)
        let fee = try fixture.captured(policy: policy(early: .fee(Money("5", currency: .usd))), closeEarly: true)
        #expect(try fixture.captured(policy: policy(early: .fee(Money("6", currency: .usd))), closeEarly: true) != fee)
    }

    @Test func equalValuesGiveEqualInputs() throws {
        let fixture = try Fixture()
        #expect(
            try fixture.captured(flows: [(5, "10"), (6, "20")]) == fixture.captured(flows: [(6, "20"), (5, "10")]))
    }
}
