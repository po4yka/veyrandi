import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDataDeliveryJobTests {
    @Test func readableDisclosureIsRequiredBeforeBytesLeaveTheJob() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .json)
        let job = try await fixture.job(prepared: prepared)
        #expect(try await job.snapshot().state == .awaitingReview)
        await #expect(throws: DomainValidationError.invalidState("unreviewed local artifact")) {
            _ = try await job.begin(operationID: prepared.id)
        }
        try await job.approveReadableDisclosure(operationID: prepared.id)
        #expect(try await job.snapshot().state == .ready)
        let attempt = try await job.begin(operationID: prepared.id)
        #expect(attempt.bytes == prepared.payload.bytes)
        try await job.record(.complete, operationID: prepared.id, attemptID: attempt.id)
        #expect(try await job.snapshot().state == .completed)
    }

    @Test(arguments: [NativeDataDeliveryOutcome.failed, .unknown, .cancelled])
    func interruptedBackupKeepsOriginalBytesAndRecovery(
        outcome: NativeDataDeliveryOutcome
    ) async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
        guard case .protectedBackup(let backup) = prepared.payload else {
            Issue.record("Expected protected backup"); return
        }
        let job = try await fixture.job(prepared: prepared)
        var wrongKey = backup.recoveryCode.keyMaterial
        wrongKey[0] ^= 1
        let wrongCode = try NativeBackupRecoveryCode(keyMaterial: wrongKey)
        await #expect(throws: NativeBackupProtectionError.invalidRecoveryCode) {
            try await job.confirmRecoveryCode(wrongCode, operationID: prepared.id)
        }
        await #expect(throws: DomainValidationError.invalidState("unreviewed local artifact")) {
            _ = try await job.begin(operationID: prepared.id)
        }
        try await job.confirmRecoveryCode(backup.recoveryCode, operationID: prepared.id)
        let first = try await job.begin(operationID: prepared.id)
        try await job.record(outcome, operationID: prepared.id, attemptID: first.id)
        let interrupted = try await job.snapshot()
        #expect(interrupted.prepared == prepared)
        #expect(interrupted.state.rawValue == outcome.rawValue)
        try await job.retry(operationID: prepared.id)
        let second = try await job.begin(operationID: prepared.id)
        #expect(first.id != second.id && first.artifactID == second.artifactID)
        #expect(first.bytes == second.bytes && second.bytes == backup.bytes)
        await #expect(throws: DomainValidationError.conflict) {
            try await job.record(.complete, operationID: prepared.id, attemptID: first.id)
        }
        #expect(try await job.snapshot().prepared == prepared)
        #expect(try await job.snapshot().state == .delivering)
    }

    @Test func anotherArtifactsLateCallbackCannotAcknowledgeThisJob() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .json)
        let job = try await fixture.job(prepared: prepared)
        try await job.approveReadableDisclosure(operationID: prepared.id)
        let attempt = try await job.begin(operationID: prepared.id)
        await #expect(throws: DomainValidationError.conflict) {
            try await job.record(.complete, operationID: UUID(), attemptID: attempt.id)
        }
        #expect(try await job.snapshot().state == .delivering)
        try await job.record(.unknown, operationID: prepared.id, attemptID: attempt.id)
        try await job.record(.complete, operationID: prepared.id, attemptID: attempt.id)
        #expect(try await job.snapshot().state == .completed)
    }
    @Test func knownOriginalDeliveryCanResolveBeforeAnotherAttemptBegins() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .json)
        let job = try await fixture.job(prepared: prepared)
        try await job.approveReadableDisclosure(operationID: prepared.id)
        let original = try await job.begin(operationID: prepared.id)
        try await job.record(.unknown, operationID: prepared.id, attemptID: original.id)
        try await job.retry(operationID: prepared.id)
        try await job.record(.complete, operationID: prepared.id, attemptID: original.id)
        #expect(try await job.snapshot().state == .completed)
        #expect(try await job.snapshot().prepared == prepared)
        await #expect(throws: DomainValidationError.invalidState("unreviewed local artifact")) {
            _ = try await job.begin(operationID: prepared.id)
        }
    }

}
