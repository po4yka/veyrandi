import VeyrandiApplication
import VeyrandiCore

/// Existing non-Planning session tests have no writable Planning fixture.
actor NativeTestPlanningDraftStore: NativePlanningDraftStore {
    func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] { [] }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
        throw DomainValidationError.invalidState("read-only test Planning store")
    }
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
        throw DomainValidationError.invalidState("read-only test Planning store")
    }
}
