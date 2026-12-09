import Foundation
import Testing
import VeyrandiCore

struct CostHierarchyTests {
    @Test func validHierarchyRequiresAllParentsAndUniqueIdentities() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let root = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Root")
        let child = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Child",
            parent: ScopedReference(spaceID: metadata.spaceID, id: root.id))
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([root, child]) }
    }

    @Test func resolvedCostParentMustHaveMatchingScope() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let foreign = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let parent = try component(
            metadata: foreign, variant: ScopedReference(spaceID: foreign.spaceID, id: EntityID()), name: "Foreign")
        let child = try component(
            metadata: metadata, variant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), name: "Child",
            parent: ScopedReference(spaceID: metadata.spaceID, id: parent.id))
        #expect(throws: DomainValidationError.self) { try CostComponent.validateHierarchy([parent, child]) }
    }

    private func trashedMetadata(like metadata: RecordMetadata) throws -> RecordMetadata {
        try RecordMetadata.fixture(
            spaceID: metadata.spaceID, createdAt: metadata.createdAt,
            state: .trashed(removedAt: metadata.createdAt.addingTimeInterval(1)))
    }

    @Test func trashedComponentWithAMissingParentPasses() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let orphan = try component(
            metadata: trashedMetadata(like: metadata), variant: variant, name: "Trashed orphan",
            parent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        let root = try component(metadata: metadata, variant: variant, name: "Root")
        try CostComponent.validateHierarchy([root, orphan])
    }

    @Test func effectiveComponentWithAMissingParentStillThrows() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let orphan = try component(
            metadata: metadata, variant: variant, name: "Orphan",
            parent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        #expect(throws: DomainValidationError.missingReference("parent cost")) {
            try CostComponent.validateHierarchy([orphan])
        }
    }

    @Test func cycleThroughATrashedComponentIsFoundFromAnEffectiveRoot() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let activeID = EntityID<CostComponent>()
        let trashedID = EntityID<CostComponent>()
        let active = try component(
            id: activeID, metadata: metadata, variant: variant, name: "Active",
            parent: ScopedReference(spaceID: metadata.spaceID, id: trashedID))
        let hidden = try component(
            id: trashedID, metadata: trashedMetadata(like: metadata), variant: variant, name: "Hidden",
            parent: ScopedReference(spaceID: metadata.spaceID, id: activeID))
        #expect(throws: DomainValidationError.invalidValue("cost cycle")) {
            try CostComponent.validateHierarchy([active, hidden])
        }
    }

    @Test func largeHierarchiesValidateAndKeepTheirErrors() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let variant = ScopedReference<PlanVariant>(spaceID: metadata.spaceID, id: EntityID())
        let count = 10000
        let ids = (0..<count).map { _ in EntityID<CostComponent>() }
        func reference(_ id: EntityID<CostComponent>) -> ScopedReference<CostComponent> {
            ScopedReference(spaceID: metadata.spaceID, id: id)
        }
        let chain = try (0..<count).map {
            try component(
                id: ids[$0], metadata: metadata, variant: variant, name: "Chain",
                parent: $0 == 0 ? nil : reference(ids[$0 - 1]))
        }
        try CostComponent.validateHierarchy(chain)
        let star = try (0..<count).map {
            try component(
                id: ids[$0], metadata: metadata, variant: variant, name: "Star",
                parent: $0 == 0 ? nil : reference(ids[0]))
        }
        try CostComponent.validateHierarchy(star)
        let cyclic = try (0..<count).map { index -> CostComponent in
            let parent: ScopedReference<CostComponent>?
            switch index {
            case 0: parent = reference(ids[count - 1])
            case count - 1: parent = reference(ids[count - 2])
            default: parent = reference(ids[index + 1])
            }
            return try component(id: ids[index], metadata: metadata, variant: variant, name: "Cycle", parent: parent)
        }
        #expect(throws: DomainValidationError.invalidValue("cost cycle")) {
            try CostComponent.validateHierarchy(cyclic)
        }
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
