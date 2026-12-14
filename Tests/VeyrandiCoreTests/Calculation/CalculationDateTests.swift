import Foundation
import Testing
import VeyrandiCore

struct CalculationDateTests {
    @Test func futureFinancialDateCannotUseEarlierBookingToBecomeAnActual() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "20")
        let roles = try DateRoles(
            financialDate: fixture.day.adding(days: 1),
            bank: BankDateRoles(booking: fixture.day), recordedAt: Date(timeIntervalSince1970: 0))
        let input = try ResolvedCalculationInput(
            record: original.record, metadata: original.metadata,
            readBasis: fixture.readBasis,
            details: CalculationInputDetails(dates: roles, disclosure: original.disclosure))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference], dateBasis: .booking),
            readBasis: fixture.readBasis, inputs: [input])
        #expect(basis.gaps == [.outsideDates(input.record.reference)])
    }

    @Test func forecastFinancialAndReportDatesBothRespectTheExplicitHorizon() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "20")
        let end = try fixture.day.adding(days: 6)
        let roles = try DateRoles(
            financialDate: end.adding(days: 1), bank: BankDateRoles(booking: fixture.day),
            recordedAt: Date(timeIntervalSince1970: 0))
        let input = try ResolvedCalculationInput(
            record: original.record, metadata: original.metadata,
            readBasis: fixture.readBasis,
            details: CalculationInputDetails(dates: roles, disclosure: original.disclosure))
        let query = try CalculationQuery(
            kind: .forecast,
            dates: CalculationDateScope(
                cutoff: fixture.day, period: FinancialDateRange(start: fixture.day, end: end), dateBasis: .booking),
            reportingCurrency: .eur, selection: [input.record.reference])
        let basis = try CalculationBasis(
            query: query, readBasis: fixture.readBasis, inputs: [input], dateEligibility: .forecastHorizon)
        #expect(basis.gaps.contains(.outsideDates(input.record.reference)))
        let balance = try CalculationQuery(
            kind: .balance, dates: CalculationDateScope(cutoff: fixture.day, dateBasis: .booking),
            reportingCurrency: .eur)
        #expect(throws: DomainValidationError.invalidValue("balance date basis")) {
            try CalculationBasis(query: balance, readBasis: fixture.readBasis, inputs: [])
        }
    }
}
