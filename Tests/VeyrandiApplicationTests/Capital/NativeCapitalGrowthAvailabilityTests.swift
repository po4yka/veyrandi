import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeCapitalGrowthAvailabilityTests {
    private func input(withdraws: Bool, years: Int) throws -> NativeCapitalGrowthInput {
        var input = NativeCapitalGrowthInput(start: try Money("1000", currency: .eur))
        input.monthlyContribution = try Money("10", currency: .eur)
        input.annualReturnPercent = try ExactDecimal("5")
        input.years = years
        input.withdraws = withdraws
        return input
    }

    @Test(arguments: [false, true])
    func resultMatchesTheThrowingCalculation(withdraws: Bool) throws {
        let fixture = try NativeEntryFixture()
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let source = try input(withdraws: withdraws, years: 2)
        let result = try #require(NativeCapitalGrowthProjection.result(source, read: read, today: fixture.day))
        #expect(result == (try NativeCapitalGrowthProjection.calculate(source, read: read, today: fixture.day)))
    }

    @Test func resultIsNilWhenTheYearsAreOutOfRange() throws {
        let fixture = try NativeEntryFixture()
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let source = try input(withdraws: false, years: 0)
        #expect(NativeCapitalGrowthProjection.result(source, read: read, today: fixture.day) == nil)
    }
}
