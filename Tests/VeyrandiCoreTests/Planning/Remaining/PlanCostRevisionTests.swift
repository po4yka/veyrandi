import Foundation
import Testing
import VeyrandiCore

/// Estimate revisions and quote expiry in `PlanCostEngine.evaluate`. The cutoff day is 2026-10-01.
struct PlanCostRevisionTests {
    private let fixture: RemainingPlanFixture

    init() throws { fixture = try RemainingPlanFixture() }

    /// An instant relative to the start of the cutoff day in UTC.
    private func instant(days: Int = 0, hours: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 10, day: 1))!
        return start.addingTimeInterval(TimeInterval(days * 86_400 + hours * 3_600))
    }

    private func estimated(_ target: String) throws -> CostComponent {
        try CostComponent(
            metadata: fixture.finance.metadata,
            variant: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.variant.id),
            definition: .init(
                name: "Quote", kind: .item,
                pricing: .init(estimate: EstimateRange(target: Money(target, currency: .usd)))))
    }

    private func revision(
        _ cost: CostComponent, target: String, observed: Date, expires: Date? = nil, revision: UInt64 = 0,
        state: LifecycleState = .active, space: SpaceID? = nil, id: EntityID<EstimateRevision> = EntityID()
    ) throws -> EstimateRevision {
        let owner = space ?? fixture.finance.metadata.spaceID
        return try EstimateRevision(
            id: id, metadata: RecordMetadata(spaceID: owner, revision: Revision(revision), state: state),
            component: .init(spaceID: owner, id: cost.id), range: EstimateRange(target: Money(target, currency: .usd)),
            basis: EstimateBasis(observedAt: observed, expiresAt: expires, source: "vendor"))
    }

    private func evaluate(
        _ costs: [CostComponent], _ revisions: [EstimateRevision]
    ) throws -> FinancialCalculationResult<PlanCostCalculation> {
        var input = PlanCostInput(
            plan: fixture.plan, variants: [fixture.variant], selected: [fixture.variant.id], components: costs)
        input.revisions = revisions
        return try PlanCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
    }

    private func target(_ result: FinancialCalculationResult<PlanCostCalculation>) throws -> ExactRational? {
        result.value?.cash.target?.value
    }

    private func decimal(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    @Test func theLatestObservationPricesTheComponent() throws {
        let cost = try estimated("100")
        let older = try revision(cost, target: "120", observed: instant(days: -3))
        let newer = try revision(cost, target: "150", observed: instant(days: -1))
        #expect(try target(evaluate([cost], [older, newer])) == (try decimal("150")))
        #expect(try target(evaluate([cost], [newer, older])) == (try decimal("150")))
        #expect(try target(evaluate([cost], [])) == (try decimal("100")))
    }

    @Test func equalObservationsPreferTheHigherRecordRevisionThenTheLowerID() throws {
        let cost = try estimated("100")
        let observed = instant(days: -1)
        let low = try revision(cost, target: "120", observed: observed, revision: 1)
        let high = try revision(cost, target: "130", observed: observed, revision: 2)
        #expect(try target(evaluate([cost], [high, low])) == (try decimal("130")))
        let first = try revision(cost, target: "140", observed: observed)
        let second = try revision(cost, target: "160", observed: observed)
        let lowerID = first.id.rawValue.uuidString < second.id.rawValue.uuidString ? first : second
        let expected = try ExactRational(#require(lowerID.range.target).amount)
        #expect(try target(evaluate([cost], [first, second])) == expected)
        #expect(try target(evaluate([cost], [second, first])) == expected)
    }

    @Test func anExpiredEffectiveRevisionAddsAGapAndKeepsTheValue() throws {
        let cost = try estimated("100")
        let expired = try revision(
            cost, target: "150", observed: instant(days: -5), expires: instant(days: -1, hours: 12))
        let result = try evaluate([cost], [expired])
        #expect(try target(result) == (try decimal("150")))
        #expect(result.gaps == ["expired estimate \(cost.id.rawValue)"])
        #expect(result.value?.gapKinds["expired estimate \(cost.id.rawValue)"] == .item)
    }

    @Test func aQuoteThatExpiresDuringTheCutoffDayIsStillValid() throws {
        let cost = try estimated("100")
        let today = try revision(cost, target: "150", observed: instant(days: -5), expires: instant(hours: 12))
        let result = try evaluate([cost], [today])
        #expect(result.gaps.isEmpty)
        let yesterday = try revision(cost, target: "150", observed: instant(days: -5), expires: instant(hours: -1))
        #expect(try evaluate([cost], [yesterday]).gaps == ["expired estimate \(cost.id.rawValue)"])
    }

    @Test func aNewerQuoteReplacesAnExpiredOne() throws {
        let cost = try estimated("100")
        let expired = try revision(cost, target: "150", observed: instant(days: -9), expires: instant(days: -2))
        let fresh = try revision(cost, target: "170", observed: instant(days: -1), expires: instant(days: 4))
        let result = try evaluate([cost], [expired, fresh])
        #expect(try target(result) == (try decimal("170")))
        #expect(result.gaps.isEmpty)
    }

    @Test func trashedAndFutureRevisionsChangeNothing() throws {
        let cost = try estimated("100")
        let trashed = try revision(
            cost, target: "150", observed: instant(days: -5), expires: instant(days: -3),
            state: .trashed(removedAt: Date().addingTimeInterval(3600)))
        let future = try revision(cost, target: "190", observed: instant(days: 1, hours: 1), expires: instant(days: 5))
        let result = try evaluate([cost], [trashed, future])
        #expect(try target(result) == (try decimal("100")))
        #expect(result.gaps.isEmpty)
    }

    @Test func invalidRevisionsFail() throws {
        let cost = try estimated("100")
        let priced = try fixture.cost("Unit", price: "10")
        #expect(throws: DomainValidationError.invalidValue("estimate revision unit price")) {
            try evaluate([priced], [revision(priced, target: "20", observed: instant(days: -1))])
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try evaluate([cost], [revision(cost, target: "20", observed: instant(days: -1), space: SpaceID())])
        }
        let stranger = try estimated("5")
        #expect(throws: DomainValidationError.missingReference("estimate revision component")) {
            try evaluate([cost], [revision(stranger, target: "20", observed: instant(days: -1))])
        }
        let id = EntityID<EstimateRevision>()
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try evaluate(
                [cost],
                [
                    revision(cost, target: "20", observed: instant(days: -1), id: id),
                    revision(cost, target: "30", observed: instant(days: -2), id: id),
                ])
        }
    }

    @Test func revisionsAreCapturedWithTheirValues() throws {
        let cost = try estimated("100")
        let one = try revision(cost, target: "150", observed: instant(days: -1), expires: instant(days: 3))
        let other = try EstimateRevision(
            id: one.id, metadata: one.metadata, component: one.component,
            range: EstimateRange(target: Money("151", currency: .usd)), basis: one.basis)
        let first = try evaluate([cost], [one]).context.inputs
        #expect(
            first.map(\.reference).contains(EntityPointer(ScopedReference(spaceID: one.metadata.spaceID, id: one.id))))
        #expect(Set(first) != Set(try evaluate([cost], [other]).context.inputs))
        let later = try EstimateRevision(
            id: one.id, metadata: one.metadata, component: one.component, range: one.range,
            basis: EstimateBasis(observedAt: one.basis.observedAt, expiresAt: instant(days: 4), source: "vendor"))
        #expect(Set(first) != Set(try evaluate([cost], [later]).context.inputs))
    }
}
