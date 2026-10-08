import Testing
import VeyrandiCore

extension DebtCalculationTests {
    @Test func capturedInputsDifferWhenAnyValueThatChangesTheResultDiffers() throws {
        let fixture = try DebtFixture()
        let term = try fixture.terms("0.10", from: -10, to: 400)
        let waiver = try fixture.noncash(.waiver, principal: "10", on: 5).settlement
        func captured(
            opened: Int = 0, settled: Int = 5, fees: [DatedDebtFee] = [], policy: DebtCalculationPolicy = .init()
        ) throws -> Set<CalculationInputRevision> {
            let dated = DatedDebtSettlement(waiver, date: try fixture.day(settled))
            let input = try fixture.input(
                terms: [term], settlements: [dated], fees: fees, opened: opened, policy: policy)
            return Set(try fixture.evaluate(input, cutoff: 20).context.inputs)
        }
        let base = try captured()
        let variants: [(String, Set<CalculationInputRevision>)] = [
            ("opening date", try captured(opened: 1)),
            ("settlement date", try captured(settled: 6)),
            ("day count", try captured(policy: DebtCalculationPolicy(dayCount: .actual360))),
            ("accrual policy", try captured(policy: DebtCalculationPolicy(accrual: .interestFree))),
            (
                "initial fees",
                try captured(policy: DebtCalculationPolicy(initialFees: Money("5", currency: .usd)))
            ),
            ("fee charge", try captured(fees: [fixture.fee("25", on: 10)])),
        ]
        for (name, variant) in variants { #expect(variant != base, "\(name) is not captured") }
        let feeDay10 = try captured(fees: [fixture.fee("25", on: 10)])
        #expect(try captured(fees: [fixture.fee("25", on: 11)]) != feeDay10)
        #expect(try captured(fees: [fixture.fee("26", on: 10)]) != feeDay10)
    }

    @Test func capturedInputsIncludeActualPartsMovementsAndTermValues() throws {
        let fixture = try DebtFixture()
        let paid = try fixture.payment(principal: "60", interest: "40", on: 3)
        let term = try fixture.terms("0.10", from: 0, to: 400)
        let input = try fixture.input(terms: [term], settlements: [paid.settlement], events: [paid.event])
        let values = try fixture.evaluate(input, cutoff: 5).context.inputs.flatMap(\.values)
        func count(_ matches: (CalculationInputValue) -> Bool) -> Int { values.filter(matches).count }
        let partAmounts = Set(
            values.compactMap { value -> Money? in
                if case .money(let name, let money) = value, name.hasPrefix("actualPart.") { return money }
                return nil
            })
        #expect(partAmounts == [try Money("60", currency: .usd), try Money("40", currency: .usd)])
        let movements = values.compactMap { value -> Money? in
            if case .money(let name, let money) = value, name.hasPrefix("movement."), name.hasSuffix(".amount") {
                return money
            }
            return nil
        }
        #expect(Set(movements) == [try Money("-60", currency: .usd), try Money("-40", currency: .usd)])
        #expect(
            count { if case .quantity(let name, _) = $0 { return name == "annualRate" } else { return false } } == 1)
    }
}
