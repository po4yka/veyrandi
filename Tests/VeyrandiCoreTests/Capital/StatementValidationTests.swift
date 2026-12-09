import Foundation
import Testing
import VeyrandiCore

struct StatementValidationTests {
    private func period() throws -> FinancialDateRange {
        try FinancialDateRange(start: CapitalCalculationFixture.date(1), end: CapitalCalculationFixture.date(28))
    }

    private func usd(_ amount: String) throws -> Money { try Money(amount, currency: .usd) }

    private func basis(
        due: Int = 28, balance: String = "-50", minimum: String = "10"
    ) throws -> StatementBasis {
        try StatementBasis(
            period: period(), dueDate: CapitalCalculationFixture.date(due), balance: usd(balance),
            minimumPayment: usd(minimum))
    }

    @Test func dueDateOnOrAfterThePeriodEndIsAccepted() throws {
        #expect(try basis(due: 28).dueDate == CapitalCalculationFixture.date(28))
        #expect(try basis(due: 29).dueDate == CapitalCalculationFixture.date(29))
    }

    @Test func dueDateBeforeThePeriodEndFails() throws {
        #expect(throws: DomainValidationError.outOfRange("statement due date")) { try basis(due: 27) }
    }

    @Test func balanceAndMinimumInDifferentCurrenciesFail() throws {
        #expect(throws: DomainValidationError.currencyMismatch) {
            try StatementBasis(
                period: period(), dueDate: CapitalCalculationFixture.date(28), balance: Money("-50", currency: .eur),
                minimumPayment: usd("10"))
        }
    }

    @Test func negativeMinimumFails() throws {
        #expect(throws: DomainValidationError.outOfRange("negative amount")) { try basis(minimum: "-1") }
    }

    @Test func statementReferencesMustBelongToTheStatementSpace() throws {
        let space = SpaceID()
        let other = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let statementBasis = try basis()
        let unit = ScopedReference<AccountUnit>(spaceID: space, id: EntityID())
        let statement = try CardStatement(metadata: metadata, accountUnit: unit, basis: statementBasis)
        #expect(statement.basis == statementBasis)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CardStatement(
                metadata: metadata, accountUnit: ScopedReference(spaceID: other, id: EntityID()), basis: statementBasis)
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CardStatement(
                metadata: metadata, accountUnit: unit,
                repaymentTarget: ScopedReference<FundingTarget>(spaceID: other, id: EntityID()), basis: statementBasis)
        }
    }

    @Test func minimumAboveTheStatementDebtFails() throws {
        #expect(throws: DomainValidationError.outOfRange("statement minimum payment")) {
            try basis(balance: "-50", minimum: "60")
        }
    }

    @Test func minimumEqualToTheStatementDebtIsAccepted() throws {
        #expect(try basis(balance: "-50", minimum: "50").minimumPayment == usd("50"))
        #expect(try basis(balance: "-50", minimum: "0").minimumPayment == usd("0"))
    }

    @Test func statementInCreditAllowsOnlyAZeroMinimum() throws {
        #expect(try basis(balance: "10", minimum: "0").balance == usd("10"))
        #expect(throws: DomainValidationError.outOfRange("statement minimum payment")) {
            try basis(balance: "10", minimum: "1")
        }
    }

    @Test func amountsBeyondTheCurrencyEntryPrecisionFail() throws {
        #expect(throws: DomainValidationError.precisionLoss) { try basis(balance: "-50", minimum: "10.001") }
        #expect(throws: DomainValidationError.precisionLoss) { try basis(balance: "-50.001", minimum: "10") }
    }
}
