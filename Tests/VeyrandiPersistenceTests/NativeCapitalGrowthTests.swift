import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The capital growth scenario states possible future capital from the person's assumptions. It records nothing.
struct NativeCapitalGrowthTests {
    private func cents(_ value: ExactQuantity) throws -> Money {
        try MoneyCalculations.quantize(value, using: .init(scale: 2, rounding: .halfEven)).money
    }

    private func read(_ fixture: NativeLedgerFixture) throws -> FinancialEngineRead {
        try fixture.read(LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book)
    }

    @Test func zeroAssumptionsKeepTheStartingCapital() throws {
        let fixture = try NativeLedgerFixture()
        let result = try NativeCapitalGrowthProjection.calculate(
            .init(start: Money("100", currency: .eur)), read: read(fixture), today: fixture.day)
        #expect(try cents(result.nominal) == Money("100", currency: .eur))
        #expect(try cents(result.real) == Money("100", currency: .eur))
        #expect(result.scenario.path.count == 120)
        #expect(result.depletion == nil)
    }

    @Test func monthlyReturnFeesTaxAndContributionsCompound() throws {
        let fixture = try NativeLedgerFixture()
        var input = NativeCapitalGrowthInput(start: try Money("1000", currency: .eur))
        input.monthlyContribution = try Money("100", currency: .eur)
        input.annualReturnPercent = try ExactDecimal("12")
        input.annualFeePercent = try ExactDecimal("1.2")
        input.taxPercent = try ExactDecimal("25")
        input.years = 1
        let result = try NativeCapitalGrowthProjection.calculate(input, read: read(fixture), today: fixture.day)
        // Each month: (capital + 100) grows 1 %, then 0.1 % fee, then 25 % tax on the positive gain.
        #expect(try cents(result.nominal) == Money("2337.89", currency: .eur))
        #expect(try cents(result.fees) == Money("20.66", currency: .eur))
        #expect(try cents(result.tax) == Money("45.96", currency: .eur))
        #expect(try cents(result.contributed) == Money("2200", currency: .eur))
        #expect(result.scenario.path.count == 12)
        // The last month ends one year after today.
        let last = try #require(result.scenario.path.last?.date)
        #expect(last.year == fixture.day.year + 1 && last.month == fixture.day.month)
    }

    @Test func inflationGivesTheValueInTodaysMoney() throws {
        let fixture = try NativeLedgerFixture()
        var input = NativeCapitalGrowthInput(start: try Money("100", currency: .eur))
        input.annualReturnPercent = try ExactDecimal("12")
        input.annualInflationPercent = try ExactDecimal("12")
        input.years = 1
        let result = try NativeCapitalGrowthProjection.calculate(input, read: read(fixture), today: fixture.day)
        // 100 × 1.01^12, and the same monthly inflation leaves 100 in today's money.
        #expect(try cents(result.nominal) == Money("112.68", currency: .eur))
        #expect(try cents(result.real) == Money("100", currency: .eur))
    }

    @Test func aWithdrawalBeyondCapitalStatesTheMonthItRunsOut() throws {
        let fixture = try NativeLedgerFixture()
        var input = NativeCapitalGrowthInput(start: try Money("100", currency: .eur))
        input.monthlyContribution = try Money("-60", currency: .eur)
        input.years = 1
        let result = try NativeCapitalGrowthProjection.calculate(input, read: read(fixture), today: fixture.day)
        #expect(result.depletion?.periodIndex == 1)
        #expect(result.depletion?.cause == .withdrawal)
        #expect(try cents(result.nominal) == Money("40", currency: .eur))
    }

    @Test func outOfRangeAssumptionsAreRefused() throws {
        let fixture = try NativeLedgerFixture()
        let start = try Money("100", currency: .eur)
        for change in [
            { (input: inout NativeCapitalGrowthInput) in input.years = 0 },
            { input in input.years = 51 },
            { input in input.taxPercent = try ExactDecimal("101") },
            { input in input.annualFeePercent = try ExactDecimal("-1") },
            { input in input.annualInflationPercent = try ExactDecimal("-1200") },
            { input in input.start = try Money("-1", currency: .eur) },
            { input in input.monthlyContribution = try Money("5", currency: .usd) },
        ] as [(inout NativeCapitalGrowthInput) throws -> Void] {
            var input = NativeCapitalGrowthInput(start: start)
            try change(&input)
            #expect(throws: DomainValidationError.self) {
                try NativeCapitalGrowthProjection.calculate(input, read: read(fixture), today: fixture.day)
            }
        }
    }
}
