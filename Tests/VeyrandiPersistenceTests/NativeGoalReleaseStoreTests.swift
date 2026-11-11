import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A reversed goal contribution keeps its reason after the store reopens.
@Test func aGoalReversalAndItsReasonSurviveRestart() async throws {
    let base = try NativeLedgerFixture()
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("goal-release.store")
    let store = try SwiftDataLedgerRepository(storeURL: url, spaceID: base.space, localOwner: base.owner)
    var read = try await store.commit(
        base.command("cash", [.account(base.source), .unit(base.sourceUnit), .opening(base.sourceOpening)]),
        expectedBasis: try await store.read(spaceID: base.space).basis, at: base.instant
    ).read
    var goal = NativeGoalInput(spaceID: base.space)
    goal.name = "Bike"; goal.currency = .eur
    let created = try NativeGoalPreparation.prepare(
        goal, amount: Money("600", currency: .eur), read: read, deviceID: base.device, at: base.instant)
    read = try await store.commit(created.command, expectedBasis: created.expectedBasis, at: base.instant).read
    var assignment = NativeGoalAssignmentInput(goal: created.source, cutoff: base.day, timeZoneIdentifier: "UTC")
    assignment.source = .pool
    let assigned = try NativeGoalAssignmentPreparation.prepare(
        assignment, amount: Money("40", currency: .eur), read: read, deviceID: base.device, at: base.instant)
    read = try await store.commit(assigned.command, expectedBasis: assigned.expectedBasis, at: base.instant).read
    var release = NativeGoalReleaseInput(
        goal: created.source, allocation: assigned.review.allocation.id, cutoff: base.day, timeZoneIdentifier: "UTC")
    release.reason = "Assigned twice"
    let reversed = try NativeGoalReleasePreparation.prepare(
        release, amount: nil, read: read, deviceID: base.device, at: base.instant)
    _ = try await store.commit(reversed.command, expectedBasis: reversed.expectedBasis, at: base.instant)

    let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: base.space, localOwner: base.owner)
    let book = try await reopened.read(spaceID: base.space).ledger
    let history = NativeGoalContributions.history(of: created.source, in: book)
    #expect(history.first?.isReversed == true)
    #expect(history.first?.releases.first?.reason == "Assigned twice")
}
