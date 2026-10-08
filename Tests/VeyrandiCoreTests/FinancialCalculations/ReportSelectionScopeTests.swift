import Foundation
import Testing
import VeyrandiCore

/// A report validates the links its query can use: links of selected tags and selected contexts.
/// A stale link of anything else cannot change the result, so it must not fail the report.
@Suite struct ReportSelectionScopeTests {
    private let fixture: LifeCalculationFixture
    private let event: LedgerEvent

    init() throws {
        fixture = try LifeCalculationFixture()
        event = try fixture.base.expense("100")
    }

    private var base: FinancialEngineFixture { fixture.base }
    private var space: SpaceID { base.metadata.spaceID }

    private func calculate(
        selection: FinancialReportSelection = .init(), associations: FinancialReportAssociations
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try FinancialReportEngine.calculate(
            .init(
                source: fixture.source([event]),
                query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                associations: associations),
            currentReadBasis: base.basis)
    }

    private func context(state: LifecycleState = .active) throws -> Context {
        try Context(
            metadata: RecordMetadata.fixture(spaceID: space, createdAt: Date(timeIntervalSince1970: 0), state: state),
            definition: .init(name: "Trip", kind: .trip))
    }

    private func missingEventLink(to context: Context) throws -> ContextLink {
        try ContextLink(
            metadata: base.metadata, context: .init(spaceID: space, id: context.id),
            target: .event(.init(spaceID: space, id: .init())))
    }

    private func missingTargetLink(to tag: VeyrandiCore.Tag) throws -> TagLink {
        try TagLink(
            target: .component(.init(spaceID: space, id: .init())), tag: .init(spaceID: space, id: tag.id))
    }

    @Test func aContextLinkToAMissingEventDoesNotFailAReportThatSelectsNoContext() throws {
        let trip = try context()
        let associations = FinancialReportAssociations(
            contexts: [trip], contextLinks: [try missingEventLink(to: trip)])
        let result = try calculate(associations: associations)
        #expect(result.value?.rows.count == 1)
    }

    @Test func aContextLinkToAMissingEventFailsAReportThatSelectsItsContext() throws {
        let trip = try context()
        let associations = FinancialReportAssociations(
            contexts: [trip], contextLinks: [try missingEventLink(to: trip)])
        var selection = FinancialReportSelection()
        selection.contexts = [.init(spaceID: space, id: trip.id)]
        #expect(throws: DomainValidationError.missingReference("context event")) {
            try calculate(selection: selection, associations: associations)
        }
    }

    @Test func aContextLinkToAnUnknownContextDoesNotFailAReportThatSelectsNoContext() throws {
        let unknown = try context()
        let link = try ContextLink(
            metadata: base.metadata, context: .init(spaceID: space, id: unknown.id),
            target: .event(.init(spaceID: space, id: event.id)))
        let result = try calculate(associations: .init(contextLinks: [link]))
        #expect(result.value?.rows.count == 1)
    }

    @Test func selectingAnUnknownContextIsAMissingReference() throws {
        let unknown = try context()
        var selection = FinancialReportSelection()
        selection.contexts = [.init(spaceID: space, id: unknown.id)]
        #expect(throws: DomainValidationError.missingReference("report selection")) {
            try calculate(selection: selection, associations: .init())
        }
    }

    @Test func aTagLinkToAMissingTargetDoesNotFailAReportThatSelectsNoTag() throws {
        let tag = try VeyrandiCore.Tag(metadata: base.metadata, name: "Holiday")
        let associations = FinancialReportAssociations(tags: [tag], tagLinks: [try missingTargetLink(to: tag)])
        let result = try calculate(associations: associations)
        #expect(result.value?.rows.count == 1)
    }

    @Test func aTagLinkToAMissingTargetFailsAReportThatSelectsItsTag() throws {
        let tag = try VeyrandiCore.Tag(metadata: base.metadata, name: "Holiday")
        let associations = FinancialReportAssociations(tags: [tag], tagLinks: [try missingTargetLink(to: tag)])
        var selection = FinancialReportSelection()
        selection.tags = [.init(spaceID: space, id: tag.id)]
        #expect(throws: DomainValidationError.missingReference("report tag target")) {
            try calculate(selection: selection, associations: associations)
        }
    }

    @Test func aTagLinkToAnUnknownTagDoesNotFailAReportThatSelectsNoTag() throws {
        let unknown = try VeyrandiCore.Tag(metadata: base.metadata, name: "Holiday")
        let link = try TagLink(
            target: .event(.init(spaceID: space, id: event.id)), tag: .init(spaceID: space, id: unknown.id))
        let result = try calculate(associations: .init(tagLinks: [link]))
        #expect(result.value?.rows.count == 1)
    }

    @Test func anOverCapApportionmentOfAnUnselectedContextDoesNotFailTheReport() throws {
        let trip = try context()
        let links = try (0..<2).map { _ in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: space, id: trip.id),
                target: .event(.init(spaceID: space, id: event.id)),
                attribution: .apportioned(Money("60", currency: .usd)))
        }
        let result = try calculate(associations: .init(contexts: [trip], contextLinks: links))
        #expect(result.value?.rows.count == 1)
    }

    private let trashed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 10))

    @Test func selectingATrashedContextIsAnInvalidState() throws {
        let trip = try context(state: trashed)
        let link = try ContextLink(
            metadata: base.metadata, context: .init(spaceID: space, id: trip.id),
            target: .event(.init(spaceID: space, id: event.id)))
        var selection = FinancialReportSelection()
        selection.contexts = [.init(spaceID: space, id: trip.id)]
        #expect(throws: DomainValidationError.invalidState("trashed report selection")) {
            try calculate(selection: selection, associations: .init(contexts: [trip], contextLinks: [link]))
        }
    }

    @Test func selectingATrashedTagIsAnInvalidState() throws {
        let tag = try VeyrandiCore.Tag(
            metadata: RecordMetadata.fixture(spaceID: space, createdAt: Date(timeIntervalSince1970: 0), state: trashed),
            name: "Holiday")
        let link = try TagLink(
            target: .event(.init(spaceID: space, id: event.id)), tag: .init(spaceID: space, id: tag.id))
        var selection = FinancialReportSelection()
        selection.tags = [.init(spaceID: space, id: tag.id)]
        #expect(throws: DomainValidationError.invalidState("trashed report selection")) {
            try calculate(selection: selection, associations: .init(tags: [tag], tagLinks: [link]))
        }
    }

    @Test func aTrashedContextThatIsNotSelectedDoesNotFailTheReport() throws {
        let trip = try context(state: trashed)
        let result = try calculate(associations: .init(contexts: [trip]))
        #expect(result.value?.rows.count == 1)
    }

    // MARK: Error order

    private func expense(_ amount: String, id: EntityID<LedgerEvent>) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: .expense, amount: money)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: space, id: component.id), unit: base.unit,
            amount: money.negated())
        return try LedgerEvent(
            id: id, metadata: base.metadata,
            dates: DateRoles(financialDate: base.day, recordedAt: base.metadata.createdAt),
            content: .init(components: [component], movements: [movement]))
    }

    /// Two selected links are invalid: one points at a missing event, the other is an over-cap
    /// apportionment of an existing event. The error must come from the lower event id every time.
    private func errorWhenMissingEventIs(
        _ missingID: EntityID<LedgerEvent>, overCapEventIs overCapID: EntityID<LedgerEvent>
    ) throws -> DomainValidationError? {
        let trip = try context()
        let overCap = try expense("100", id: overCapID)
        let shares = try (0..<2).map { _ in
            try ContextLink(
                metadata: base.metadata, context: .init(spaceID: space, id: trip.id),
                target: .event(.init(spaceID: space, id: overCapID)),
                attribution: .apportioned(Money("60", currency: .usd)))
        }
        let missing = try ContextLink(
            metadata: base.metadata, context: .init(spaceID: space, id: trip.id),
            target: .event(.init(spaceID: space, id: missingID)))
        var selection = FinancialReportSelection()
        selection.contexts = [.init(spaceID: space, id: trip.id)]
        do {
            _ = try FinancialReportEngine.calculate(
                .init(
                    source: fixture.source([overCap]),
                    query: .init(period: .init(start: base.day, end: base.day), selection: selection),
                    associations: .init(contexts: [trip], contextLinks: shares + [missing])),
                currentReadBasis: base.basis)
            return nil
        } catch let error as DomainValidationError {
            return error
        }
    }

    private let lowID = EntityID<LedgerEvent>(UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)))
    private let highID = EntityID<LedgerEvent>(
        UUID(uuid: (255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255)))

    @Test func theLowerEventIdDecidesWhichInvalidLinkIsReported() throws {
        for _ in 0..<20 {
            let lowMissing = try errorWhenMissingEventIs(lowID, overCapEventIs: highID)
            #expect(lowMissing == .missingReference("context event"))
            let highMissing = try errorWhenMissingEventIs(highID, overCapEventIs: lowID)
            #expect(highMissing == .outOfRange("context shares"))
        }
    }
}
