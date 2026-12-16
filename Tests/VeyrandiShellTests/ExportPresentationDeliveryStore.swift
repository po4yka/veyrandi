import Foundation
import VeyrandiApplication
import VeyrandiCore

actor ExportPresentationDeliveryStore: NativeDeferredDataDeliveryStore {
    private var values: [UUID: NativeDeferredDataDelivery] = [:]
    var failBeforeSave = false
    private var failReads = false
    private(set) var saves = 0
    func configureReadFailure() { failReads = true }
    var loseAcknowledgement = false
    func failNextSave(afterSave: Bool) {
        failBeforeSave = !afterSave; loseAcknowledgement = afterSave
    }
    func read(artifactID: UUID) throws -> NativeDeferredDataDelivery? {
        if failReads { throw ExportPresentationFailure.unavailable }
        return values[artifactID]
    }
    func discard(artifactID: UUID) throws {
        if failReads { throw ExportPresentationFailure.unavailable }
        values[artifactID] = nil
    }
    func pending() -> [NativeDeferredDataDelivery] { values.values.filter { $0.state != .completed } }
    func save(_ value: NativeDeferredDataDelivery, expectedRevision: Revision?) throws -> NativeDeferredDataDelivery {
        saves += 1
        let previous = values[value.prepared.id]
        guard previous?.revision == expectedRevision else { throw DomainValidationError.conflict }
        if let previous {
            guard previous.prepared == value.prepared, previous.registry == value.registry else {
                throw DomainValidationError.conflict
            }
        }
        if failBeforeSave { failBeforeSave = false; throw ExportPresentationFailure.unavailable }
        let saved = try NativeDeferredDataDelivery(
            prepared: value.prepared, registry: value.registry,
            revision: expectedRevision.map { try $0.advanced() } ?? .initial, state: value.state,
            attemptID: value.attemptID, unknownAttemptID: value.unknownAttemptID)
        values[value.prepared.id] = saved
        if loseAcknowledgement { loseAcknowledgement = false; throw ExportPresentationFailure.unavailable }
        return saved
    }
}
