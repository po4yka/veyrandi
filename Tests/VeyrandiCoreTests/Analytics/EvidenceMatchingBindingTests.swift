import Foundation
import Testing
import VeyrandiCore

struct EvidenceMatchingBindingTests {
    private struct Setup {
        let fixture: AnalyticsFixture
        let spaceID: SpaceID
        let identity: ExternalAccountIdentity

        init() throws {
            fixture = try AnalyticsFixture()
            spaceID = fixture.context.basis.spaceID
            identity = try ExternalAccountIdentity(connectorID: "bank", connection: EntityID(), accountID: "card")
        }

        func bind(
            _ identity: ExternalAccountIdentity? = nil, space: SpaceID? = nil, state: LifecycleState = .active,
            id: EntityID<ExternalAccountBinding> = EntityID()
        ) throws -> ExternalAccountBinding {
            let owner = space ?? spaceID
            return try ExternalAccountBinding(
                id: id,
                metadata: RecordMetadata(spaceID: owner, createdAt: Date(timeIntervalSince1970: 0), state: state),
                source: identity ?? self.identity,
                account: .init(spaceID: owner, id: EntityID()))
        }

        func run(_ bindings: [ExternalAccountBinding]) throws -> FinancialCalculationResult<EvidenceMatchingResult> {
            try EvidenceMatchingEngine.candidates(
                context: fixture.context, current: fixture.context.basis,
                records: EvidenceMatchingRecords(evidence: [], accountBindings: bindings))
        }
    }

    @Test func twoActiveBindingsForOneExternalAccountFail() throws {
        let setup = try Setup()
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try setup.run([setup.bind(), setup.bind()])
        }
    }

    @Test func inactiveDuplicateBindingPassesAndEveryBindingIsCaptured() throws {
        let setup = try Setup()
        let active = try setup.bind()
        let archived = try setup.bind(state: .archived)
        let result = try setup.run([active, archived])
        let captured = Set(result.context.inputs.map(\.reference))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: setup.spaceID, id: active.id))))
        #expect(captured.contains(EntityPointer(ScopedReference(spaceID: setup.spaceID, id: archived.id))))
    }

    @Test func bindingOfAnotherSpaceFails() throws {
        let setup = try Setup()
        #expect(throws: DomainValidationError.scopeMismatch) {
            try setup.run([setup.bind(space: SpaceID())])
        }
    }

    @Test func repeatedBindingIDFails() throws {
        let setup = try Setup()
        let id = EntityID<ExternalAccountBinding>()
        let other = try ExternalAccountIdentity(connectorID: "bank", connection: EntityID(), accountID: "savings")
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try setup.run([setup.bind(id: id), setup.bind(other, id: id)])
        }
    }
}
