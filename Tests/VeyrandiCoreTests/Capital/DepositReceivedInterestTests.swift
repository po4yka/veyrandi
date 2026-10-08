import Foundation
import Testing
import VeyrandiCore

/// Received interest links of a deposit agreement, checked through `DepositEngine.evaluate`.
struct DepositReceivedInterestTests {
    private struct Fixture {
        let metadata: RecordMetadata
        let unit: AccountUnit

        init() throws {
            metadata = try RecordMetadata(spaceID: SpaceID())
            let account = try Account(metadata: metadata, name: "Deposit", type: .bank)
            unit = try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        }

        /// A trashed record needs an update time at or after its removal time.
        static func removalTime(of state: LifecycleState) -> Date? {
            if case .trashed(let removedAt) = state { return removedAt }
            return nil
        }

        func event(
            purpose: ComponentPurpose, on day: FinancialDate, state: LifecycleState = .active
        ) throws -> (event: LedgerEvent, reference: ScopedReference<EventComponent>) {
            let record = try RecordMetadata(
                spaceID: metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
                updatedAt: Self.removalTime(of: state), state: state)
            let component = try EventComponent(metadata: record, purpose: purpose, amount: Money("10", currency: .usd))
            let movement = try AccountMovement(
                metadata: record, component: ScopedReference(spaceID: metadata.spaceID, id: component.id), unit: unit,
                amount: Money("10", currency: .usd))
            let event = try LedgerEvent(
                metadata: record, dates: DateRoles(financialDate: day),
                content: LedgerEventContent(components: [component], movements: [movement]))
            return (event, ScopedReference(spaceID: metadata.spaceID, id: component.id))
        }

        /// A deposit open from 2026-01-01 to 2026-01-20, evaluated at 2026-01-10.
        func evaluate(
            links: [ScopedReference<EventComponent>], events: [LedgerEvent]
        ) throws -> FinancialCalculationResult<DepositScenario> {
            let agreement = try DepositAgreement(
                metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: unit.id),
                principal: Money("1000", currency: .usd), receivedInterest: links)
            let opened = try CapitalCalculationFixture.date(1)
            let maturity = try CapitalCalculationFixture.date(20)
            let terms = try DepositTerms(
                metadata: metadata, agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
                effective: FinancialDateRange(start: opened, end: maturity),
                policy: DepositPolicy(annualRate: ExactDecimal("0.10")))
            let input = try DepositCalculationInput(
                agreement: agreement, opened: opened, maturity: maturity, terms: [terms], events: events)
            let context = try CapitalCalculationFixture.context(
                metadata: metadata, cutoff: CapitalCalculationFixture.date(10))
            return try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        }
    }

    private func day(_ day: Int, month: Int = 1) throws -> FinancialDate {
        try CapitalCalculationFixture.date(day, month: month)
    }

    @Test func linkedInterestInsideTheDepositDatesKeepsTheAmounts() throws {
        let fixture = try Fixture()
        let interest = try fixture.event(purpose: .interest, on: day(5))
        let linked = try fixture.evaluate(links: [interest.reference], events: [interest.event])
        let plain = try fixture.evaluate(links: [], events: [])
        #expect(linked.value?.terminal == plain.value?.terminal)
        #expect(linked.value?.grossInterest == plain.value?.grossInterest)
        for date in try [day(1), day(20)] {
            let edge = try fixture.event(purpose: .interest, on: date)
            _ = try fixture.evaluate(links: [edge.reference], events: [edge.event])
        }
    }

    @Test func linkedInterestOutsideTheDepositDatesFails() throws {
        let fixture = try Fixture()
        for date in try [CapitalCalculationFixture.date(31, month: 12, year: 2025), day(21)] {
            let outside = try fixture.event(purpose: .interest, on: date)
            #expect(throws: DomainValidationError.outOfRange("deposit received interest date")) {
                try fixture.evaluate(links: [outside.reference], events: [outside.event])
            }
        }
    }

    @Test func linkToTheWrongComponentFails() throws {
        let fixture = try Fixture()
        let principal = try fixture.event(purpose: .depositReturn, on: day(5))
        let trashed = try fixture.event(
            purpose: .interest, on: day(5), state: .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        let missing = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: EntityID())
        #expect(throws: DomainValidationError.invalidValue("deposit received interest")) {
            try fixture.evaluate(links: [principal.reference], events: [principal.event])
        }
        #expect(throws: DomainValidationError.invalidValue("deposit received interest")) {
            try fixture.evaluate(links: [trashed.reference], events: [trashed.event])
        }
        #expect(throws: DomainValidationError.missingReference("deposit received interest")) {
            try fixture.evaluate(links: [missing], events: [])
        }
    }

    @Test func linkedInterestEventIsCaptured() throws {
        let fixture = try Fixture()
        let interest = try fixture.event(purpose: .interest, on: day(5))
        let result = try fixture.evaluate(links: [interest.reference], events: [interest.event])
        let captured = Set(result.context.inputs.map(\.reference))
        #expect(
            captured.contains(EntityPointer(ScopedReference(spaceID: fixture.metadata.spaceID, id: interest.event.id))))
    }
}
