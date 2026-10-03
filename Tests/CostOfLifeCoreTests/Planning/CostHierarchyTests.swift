import CostOfLifeCore
import Testing

struct CostHierarchyTests {
    @Test func validHierarchyRequiresAllParentsAndUniqueIdentities() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let root = try component(metadata: metadata, variant: variant, name: "Root")
        let child = try component(
            metadata: metadata, variant: variant, name: "Child",
            parent: ScopedReference(spaceID: metadata.spaceID, id: root.id))
        try CostComponent.validateHierarchy([root, child])
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([child]) }
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([root, root]) }
    }

    @Test func indirectCostCycleIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let firstID = EntityID<CostComponent>()
        let secondID = EntityID<CostComponent>()
        let first = try component(
            id: firstID, metadata: metadata, variant: variant, name: "First",
            parent: ScopedReference(spaceID: metadata.spaceID, id: secondID))
        let second = try component(
            id: secondID, metadata: metadata, variant: variant, name: "Second",
            parent: ScopedReference(spaceID: metadata.spaceID, id: firstID))
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([first, second]) }
    }

    @Test func costParentCannotCrossPlanVariants() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let root = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Root")
        let child = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Child",
            parent: ScopedReference(spaceID: metadata.spaceID, id: root.id))
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([root, child]) }
    }

    @Test func resolvedCostParentMustHaveMatchingScope() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let foreign = try RecordMetadata(spaceID: SpaceID())
        let parent = try component(
            metadata: foreign, variant: ScopedReference(spaceID: foreign.spaceID, id: EntityID()), name: "Foreign")
        let child = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Child",
            parent: ScopedReference(spaceID: metadata.spaceID, id: parent.id))
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([parent, child]) }
    }

    private func component(
        id: EntityID<CostComponent> = .init(), metadata: RecordMetadata,
        variant: ScopedReference<PlanVariant>, name: String, parent: ScopedReference<CostComponent>? = nil
    ) throws -> CostComponent {
        try CostComponent(
            id: id, metadata: metadata, variant: variant,
            definition: CostDefinition(
                name: name, kind: .item, parent: parent, pricing: CostPricing(estimate: EstimateRange())))
    }
}
