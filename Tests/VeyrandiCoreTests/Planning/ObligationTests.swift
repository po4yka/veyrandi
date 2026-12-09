import Foundation
import Testing
import VeyrandiCore

struct ObligationTests {
    @Test func acceptedCoverageReducesNeedOnce() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let obligation = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(
                direction: .payable, due: Money("900", currency: .eur),
                dueDate: FinancialDate(year: 2026, month: 10, day: 3))
        )
        let coverage = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: obligation.id),
            actualComponent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            amounts: CoverageAmounts(
                obligationMoney: Money("300", currency: .eur), actualMoney: Money("300", currency: .eur))
        )
        #expect(try obligation.remaining(after: [coverage]) == Money("600", currency: .eur))
        #expect(throws: DomainValidationError.self) { try obligation.remaining(after: [coverage, coverage]) }
    }

    @Test func overcoverageIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let obligation = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(
                direction: .payable, due: Money("900", currency: .eur),
                dueDate: FinancialDate(year: 2026, month: 10, day: 3))
        )
        let coverage = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: obligation.id),
            actualComponent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            amounts: CoverageAmounts(
                obligationMoney: Money("901", currency: .eur), actualMoney: Money("901", currency: .eur))
        )
        #expect(throws: DomainValidationError.self) { try obligation.remaining(after: [coverage]) }
    }
}
