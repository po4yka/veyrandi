import Testing
import VeyrandiCore

/// A ledger event can name the one place where it happened. The place must belong to the space of the event.
@Suite struct LedgerEventPlaceTests {
    private let base: FinancialEngineFixture

    init() throws { base = try FinancialEngineFixture() }

    private func event(place: ScopedReference<Place>?) throws -> LedgerEvent {
        let money = try Money("12", currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: .expense, amount: money)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
            unit: base.unit, amount: money.negated())
        return try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [component], movements: [movement], annotations: .init(place: place)))
    }

    @Test func anEventKeepsItsPlace() throws {
        let place = try Place(metadata: base.metadata, name: "Central Market")
        let reference = ScopedReference<Place>(spaceID: base.metadata.spaceID, id: place.id)
        #expect(try event(place: reference).content.annotations.place == reference)
    }

    @Test func anEventWithDefaultAnnotationsHasNoPlace() throws {
        #expect(try event(place: nil).content.annotations.place == nil)
        #expect(LedgerEventAnnotations().place == nil)
    }

    @Test func aPlaceOfAnotherSpaceIsRejected() throws {
        let other = ScopedReference<Place>(spaceID: SpaceID(), id: .init())
        #expect(throws: DomainValidationError.scopeMismatch) { try event(place: other) }
    }
}
