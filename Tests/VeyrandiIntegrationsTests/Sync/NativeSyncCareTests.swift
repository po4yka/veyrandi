import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

@MainActor
struct NativeSyncCareTests {
    let scene: NativeSyncCopyScene

    init() throws { scene = try NativeSyncCopyScene() }

    @Test func removalThroughTheCareFlow() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        var changes = 0
        let care = NativeSyncCare(engine: all[0].engine) { changes += 1 }
        await care.startRemoval()
        guard case .list(let list) = care.removal else { Issue.record("no removal list"); return }
        #expect(list.devices.count == 2)
        #expect(care.selected.isEmpty)
        care.selected = [try await all[1].recordID()]
        await care.makeRemoval()
        guard case .kit(let made) = care.removal else { Issue.record("no new kit"); return }
        #expect(try await all[0].engine.codes(of: made.kit).kitCode.text == made.kitCode.text)
        await care.completeRemoval()
        guard case .done(let result) = care.removal else { Issue.record("no result"); return }
        #expect(result.kitCode.text == made.kitCode.text)
        #expect(result.unconfirmed.map(\.id) == [try await all[2].recordID()])
        #expect(care.unconfirmed.map(\.id) == [try await all[2].recordID()])
        #expect(care.pending == nil)
        #expect(care.failure == nil)
        #expect(changes == 3)

        let other = NativeSyncCare(engine: all[2].engine) {}
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        await other.load(try await all[2].engine.status())
        #expect(other.question != nil)
        #expect(await other.enter("ZZZZZ-ZZZZZ") == false)
        #expect(other.failure == .wrongKitCode)
        #expect(await other.enter(NativeSyncRecoveryKit.prefix + "-BROKEN") == false)
        #expect(other.failure == .wrongRecoveryKit)
        #expect(await other.enter(" \(result.kitCode.text)\n"))
        #expect(other.question == nil)
        _ = try await all[2].engine.sync(at: scene.at(310))
        _ = try await all[0].engine.sync(at: scene.at(320))
        await care.load(try await all[0].engine.status())
        #expect(care.unconfirmed.isEmpty)
        care.closeRemoval()
        #expect(care.removal == nil)
    }

    @Test func enteredKitCodeShowsTheEarlierCopy() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let old = try await scene.lastZone(of: all[2])
        let (made, _) = try await scene.remove([all[1]], on: all[0])
        await scene.cloud.setZone(old.salt, key: old)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        let box = CareBox()
        let engine = all[2].engine
        let later = scene.at(310)
        let shown = NativeSyncCare(engine: engine) {
            guard let status = try? await engine.sync(at: later) else { return }
            await box.care?.load(status)
        }
        box.care = shown
        await shown.load(try await all[2].engine.status())
        #expect(await shown.enter(made.kitCode.text))
        #expect(shown.earlierCopies == 1)
    }

    @Test func cancelledRemovalSaysTheKitIsNotValid() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let care = NativeSyncCare(engine: all[0].engine) {}
        await care.startRemoval()
        care.selected = [try await all[1].recordID()]
        await care.makeRemoval()
        await care.cancelRemoval()
        #expect(care.removal == nil)
        #expect(care.pending == nil)
        #expect(care.failure == .removalNotDone)
    }

    @Test func pendingRemovalContinuesAtTheShownKit() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let made = try await scene.prepare([all[1]], on: all[0])
        let care = NativeSyncCare(engine: all[0].engine) {}
        await care.load(try await all[0].engine.status())
        #expect(care.pending != nil)
        await care.continueRemoval()
        guard case .kit(let shown) = care.removal else { Issue.record("no kit"); return }
        #expect(shown.kit == made.kit)
    }

    @Test func aLoadDuringAnActionRunsAfterTheAction() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        final class Box { var care: NativeSyncCare? }
        let box = Box()
        let care = NativeSyncCare(engine: engine) {
            _ = try? await engine.sync(at: scene.at(300))
            if let status = try? await engine.status() { await box.care?.load(status) }
        }
        box.care = care
        await care.load(try await engine.status())
        #expect(care.otherCopies.isEmpty)
        _ = try await scene.makeCopy(grants: [all[0]])
        await care.writeKeyRecords()
        #expect(!care.working)
        #expect(care.otherCopies.count == 1)
    }

    @Test func anotherCopyIsJoinedAndThenRefused() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        _ = try await scene.makeCopy(grants: [all[0]])
        let care = NativeSyncCare(engine: engine) {}
        await care.load(try await engine.sync(at: scene.at(300)))
        let copy = try #require(care.otherCopies.first)
        care.join(copy)
        care.join(copy)
        #expect(care.joining == [copy])
        await care.refuse(copy)
        #expect(care.failure == nil)
        #expect(care.otherCopies.isEmpty)
        #expect(care.joining.isEmpty)
        #expect(try await engine.otherCopies().isEmpty)
    }

    @Test func syncOffClearsTheCopiesAndCodesComeFromTheEngine() async throws {
        let (all, kit) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        let care = NativeSyncCare(engine: engine) {}
        let codes = try #require(await care.codes(of: kit))
        #expect(codes.kitCode.text == (try await engine.codes(of: kit)).kitCode.text)
        await care.deleteEarlierCopies()
        #expect(care.failure == nil)
        #expect(care.earlierCopies == 0)
        try await engine.disable()
        await care.load(try await engine.status())
        #expect(care.earlierCopies == 0)
        #expect(care.otherCopies.isEmpty)
    }

    @Test func aConfirmedRemovalCanCancelAfterAnInterruptedCopy() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        _ = try await engine.startRemoval(at: scene.at(200))
        let kit = try await engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        await scene.cloud.setFailMakeZone(true)
        await #expect(throws: NativeSyncError.transport) { _ = try await engine.completeRemoval() }
        let reopened = NativeSyncCare(engine: engine) {}
        await reopened.load(try await engine.status())
        await reopened.continueRemoval()
        guard case .kit(let displayed) = reopened.removal else {
            Issue.record("No cancellation surface after interrupted copy")
            return
        }
        #expect(displayed.kit == kit.kit)
        #expect(reopened.pending?.stepSixStarted == false)
        await reopened.cancelRemoval()
        #expect(reopened.pending == nil)
        #expect(try await engine.status().enabled)
    }

    @Test func aPendingRemovalWithoutAKitContinuesAtTheList() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        let list = try await engine.startRemoval(at: scene.at(200))
        let care = NativeSyncCare(engine: engine) {}
        await care.load(try await engine.status())
        await care.continueRemoval()
        guard case .list(let shown) = care.removal else { Issue.record("no list"); return }
        #expect(shown == list)
        #expect(care.selected == list.selected)
        #expect(!care.withoutGrants)
    }

    @Test func theAnswerNoEndsTheStopAndAFailureCanBeCleared() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        await scene.cloud.setRecoveryRecord(
            try scene.crypto.seal(
                try scene.crypto.newKey(), epoch: 1, with: try scene.crypto.newRecoveryKit(spaceID: scene.space)))
        await #expect(throws: NativeSyncError.stopStored) { _ = try await engine.sync(at: scene.at(300)) }
        let care = NativeSyncCare(engine: engine) {}
        await care.load(try await engine.status())
        #expect(care.question != nil)
        await care.answerNo()
        #expect(care.question == nil)
        #expect(await care.enter("ZZZZZ-ZZZZZ") == false)
        #expect(care.failure != nil)
        care.clearFailure()
        #expect(care.failure == nil)
    }

    @Test func startAgainAfterSyncOff() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        try await all[0].engine.disable()
        let care = NativeSyncCare(engine: all[0].engine) {}
        #expect(await all[0].keys.vault(spaceID: scene.space) != nil)
        await care.startAgain()
        #expect(care.failure == nil)
        #expect(await all[0].keys.vault(spaceID: scene.space) == nil)
        #expect(await all[0].keys.grantKey(spaceID: scene.space) == nil)
    }
}

@MainActor
private final class CareBox {
    var care: NativeSyncCare?
}
