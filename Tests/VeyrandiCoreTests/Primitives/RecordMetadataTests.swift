import Foundation
import Testing
import VeyrandiCore

struct RecordMetadataTests {
    @Test("Trash timestamps cannot precede creation")
    func rejectsImpossibleRemoval() throws {
        let created = Date(timeIntervalSinceReferenceDate: 100)
        #expect(throws: DomainValidationError.self) {
            try RecordMetadata(
                spaceID: .init(), createdAt: created, state: .trashed(removedAt: created.addingTimeInterval(-1)))
        }
    }
    @Test("The trash recovery window is 30 days")
    func recoveryWindow() {
        #expect(LifecycleState.recoveryWindow == 2_592_000)
    }
    @Test("Lifecycle flags follow the state")
    func lifecycleFlags() {
        let removed = Date(timeIntervalSinceReferenceDate: 10)
        #expect(LifecycleState.active.isActive && LifecycleState.active.hasFinancialEffect)
        #expect(!LifecycleState.archived.isActive && LifecycleState.archived.hasFinancialEffect)
        let trashed = LifecycleState.trashed(removedAt: removed)
        #expect(!trashed.isActive && !trashed.hasFinancialEffect)
    }
    @Test("Space names are trimmed and bounded")
    func spaceNames() throws {
        let owner = EntityID<LocalIdentity>()
        #expect(try Space(name: "  Home  ", ownerID: owner).name == "Home")
        #expect(try Space(name: String(repeating: "a", count: 100), ownerID: owner).name.count == 100)
        for invalid in ["\u{200B}", "   ", "", "Ho\u{200B}me", String(repeating: "a", count: 101)] {
            #expect(throws: DomainValidationError.invalidValue("space name")) {
                try Space(name: invalid, ownerID: owner)
            }
        }
    }
}
