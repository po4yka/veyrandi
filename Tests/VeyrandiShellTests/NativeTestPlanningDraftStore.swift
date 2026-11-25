import VeyrandiApplication
import VeyrandiCore

actor NativeTestPlanningDraftStore: NativePlanningDraftStore {
    func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] { [] }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
        throw DomainValidationError.invalidState("read-only test Planning store")
    }
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
        throw DomainValidationError.invalidState("read-only test Planning store")
    }
}
