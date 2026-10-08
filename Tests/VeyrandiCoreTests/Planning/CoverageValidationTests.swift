import Foundation
import Testing
@testable import VeyrandiCore

@Suite("Actual coverage validation")
struct CoverageValidationTests {
    let spaceID = SpaceID()

    func component(_ number: Int) throws -> ScopedReference<EventComponent> {
        let uuid = try #require(UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number)))
        return ScopedReference(spaceID: spaceID, id: EntityID(uuid))
    }

    func coverage(
        _ component: ScopedReference<EventComponent>, _ amount: String, currency: Currency = .eur,
        state: LifecycleState = .active
    ) throws -> PaidCoverage {
        let money = try Money(amount, currency: currency)
        return try PaidCoverage(
            metadata: RecordMetadata.fixture(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state),
            obligation: ScopedReference(spaceID: spaceID, id: EntityID()), actualComponent: component,
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
    }

    @Test func errorIdentityDoesNotDependOnDictionaryOrder() throws {
        let components = try (1...6).map(component)
        let missingBasis = try coverage(component(7), "1")
        for lowerExceedsLimit in [true, false] {
            let expected: DomainValidationError =
                lowerExceedsLimit ? .outOfRange("actual coverage") : .currencyMismatch
            // The lowest identifier decides the error: it is the first of alternating violations.
            let items = try components.enumerated().map { offset, reference in
                (offset % 2 == 0) == lowerExceedsLimit
                    ? try coverage(reference, "20") : try coverage(reference, "20", currency: .usd)
            }
            for _ in 0..<50 {
                let available = Dictionary(
                    uniqueKeysWithValues: try components.shuffled().map { ($0, try Money("10", currency: .eur)) })
                #expect(throws: expected) {
                    try CoverageValidation.validateActualCoverage(
                        (items + [missingBasis]).shuffled(), available: available)
                }
            }
        }
    }

    @Test func fundingConsumptionErrorFollowsIdentifierOrder() throws {
        let references = try (1...6).map(component)
        let day = try FinancialDate(year: 2024, month: 1, day: 1)
        for lowerExceedsLimit in [true, false] {
            // Components that are left out of the lookup fail with a missing cap; the others exceed their limit.
            let expected: DomainValidationError =
                lowerExceedsLimit ? .outOfRange("funding actual consumption") : .missingReference("funding actual cap")
            for _ in 0..<50 {
                var state = FundingConsumptionState()
                var lookup: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)] = [:]
                for (offset, reference) in references.enumerated().shuffled() {
                    try state.include(reference: reference, value: ExactRational(ExactDecimal("20")), policy: nil)
                    if (offset % 2 == 0) == lowerExceedsLimit {
                        let metadata = try RecordMetadata(spaceID: spaceID)
                        let limited = try EventComponent(
                            id: reference.id, metadata: metadata, purpose: .income, amount: Money("10", currency: .eur))
                        lookup[reference] = (limited, day, true)
                    }
                }
                #expect(throws: expected) { try state.validate(components: lookup, cutoff: day) }
            }
        }
    }

    @Test(.timeLimit(.minutes(1))) func largeCoverageSetsValidateInLinearTime() throws {
        let components = try (1...5000).map(component)
        let items = try components.map { try coverage($0, "5") }
        let available = Dictionary(uniqueKeysWithValues: try components.map { ($0, try Money("5", currency: .eur)) })
        let clock = ContinuousClock()
        let elapsed = try clock.measure {
            try CoverageValidation.validateActualCoverage(items, available: available)
        }
        // Quadratic behavior needs about 15 seconds for this size; linear needs milliseconds.
        #expect(elapsed < .seconds(2))
        let over = try items + [coverage(components[4999], "0.01")]
        #expect(throws: DomainValidationError.outOfRange("actual coverage")) {
            try CoverageValidation.validateActualCoverage(over, available: available)
        }
    }

    @Test func trashedCoverageNeedsNoBasisAndEffectiveCoverageDoes() throws {
        let missing = try component(1)
        let trashed = try coverage(missing, "5", state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        try CoverageValidation.validateActualCoverage([trashed], available: [:])
        #expect(throws: DomainValidationError.missingReference("actual coverage basis")) {
            try CoverageValidation.validateActualCoverage([coverage(missing, "5")], available: [:])
        }
        let known = try component(2)
        let hidden = try coverage(known, "9", state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        try CoverageValidation.validateActualCoverage(
            [hidden, coverage(known, "5")], available: [known: Money("5", currency: .eur)])
    }
}
