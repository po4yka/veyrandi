import Foundation
import Testing
import VeyrandiCore

/// Report totals stay exact rationals. Rows with distinct split and account-share denominators therefore
/// make the sum grow until the 4096-digit rational limit stops the calculation. The failure is typed and no
/// partial report is returned. Quantizing totals is a product decision that is still open.
@Suite struct FinancialReportExactLimitTests {
    /// Primes above 1,000,000 give every row a different reduced denominator.
    static func primes(count: Int) -> [Int] {
        var found: [Int] = []
        var candidate = 1_000_003
        while found.count < count {
            if (2...Int(Double(candidate).squareRoot())).allSatisfy({ candidate % $0 != 0 }) { found.append(candidate) }
            candidate += 2
        }
        return found
    }

    static func cents(_ value: Int) -> String { "\(value / 100).\(String(format: "%02d", value % 100))" }

    /// Each event pays a prime amount of cents from two accounts and splits it into 1.00 and the rest.
    static func report(
        components count: Int
    ) throws -> Result<FinancialCalculationResult<FinancialReport>, any Error> {
        let base = try FinancialEngineFixture()
        let second = try Account(metadata: base.metadata, name: "Second", type: .bank)
        let secondUnit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: second.id), currency: .usd)
        let space = base.metadata.spaceID
        let groceries = try Category(metadata: base.metadata, name: "Groceries", color: .housing)
        let events = try primes(count: count).map { prime -> LedgerEvent in
            let total = try Money(cents(prime), currency: .usd)
            let component = try EventComponent(metadata: base.metadata, purpose: .expense, amount: total)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let small = try Money("0.01", currency: .usd)
            let movements = [
                try AccountMovement(
                    metadata: base.metadata, component: reference, unit: base.unit, amount: small.negated()),
                try AccountMovement(
                    metadata: base.metadata, component: reference, unit: secondUnit,
                    amount: Money(cents(prime - 1), currency: .usd).negated()),
            ]
            let splits = [
                try ClassificationSplit(
                    metadata: base.metadata, component: reference, amount: Money("1.00", currency: .usd),
                    category: .init(spaceID: space, id: groceries.id)),
                try ClassificationSplit(
                    metadata: base.metadata, component: reference, amount: Money(cents(prime - 100), currency: .usd)),
            ]
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day),
                content: .init(components: [component], movements: movements, classifications: splits))
        }
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account, second], units: [base.unit, secondUnit],
            openings: [base.opening], events: events, catalog: .init(categories: [groceries]))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        var selection = FinancialReportSelection()
        selection.categories = [.init(spaceID: space, id: groceries.id)]
        selection.accounts = [.init(spaceID: space, id: base.account.id)]
        let read = FinancialReportRead(
            source: try .init(context: context, ledger: ledger),
            query: .init(period: try .init(start: base.day, end: base.day), selection: selection))
        return Result { try FinancialReportEngine.calculate(read, currentReadBasis: base.basis) }
    }

    /// 683 rows is the smallest count for this data set; the exact sum of 682 rows still fits.
    @Test func manyRowsWithDistinctDenominatorsFailClosedWithoutAPartialReport() throws {
        let outcome = try Self.report(components: 683)
        guard case .failure(let error) = outcome else {
            Issue.record("Expected the rational representation limit, got a report")
            return
        }
        #expect(error as? DomainValidationError == .outOfRange("rational representation"))
    }

    @Test func fewerRowsWithDistinctDenominatorsStillGiveAnExactTotal() throws {
        let result = try Self.report(components: 682).get()
        let report = try #require(result.value)
        #expect(report.rows.count == 682)
        #expect(result.coverage == .complete)
    }
}
