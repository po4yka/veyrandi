import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

@MainActor
struct NativeSyncCareStateTests {
    let scene: NativeSyncCopyScene

    init() throws { scene = try NativeSyncCopyScene() }

    @Test func otherCopyIsShownJoinedOnceAndRefused() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let made = try await scene.makeCopy(grants: [all[0]])
        let check = try scene.crypto.copyCheck(of: made.kit)
        let status = try await all[0].engine.sync(at: scene.at(300))
        let care = NativeSyncCare(engine: all[0].engine) {}
        await care.load(status)
        #expect(care.otherCopies.map(\.copyCheck) == [check])
        await care.load(.off)
        #expect(care.otherCopies.isEmpty)
        #expect(care.earlierCopies == 0)
        await care.load(status)
        let copy = try #require(care.otherCopies.first)
        #expect(copy.copyCheck == check)
        care.join(copy)
        care.join(copy)
        #expect(care.joining == [copy])
        await care.refuse(copy)
        #expect(care.failure == nil)
        #expect(care.otherCopies.isEmpty)
        #expect(care.joining.isEmpty)
        _ = try await all[0].engine.sync(at: scene.at(310))
        #expect(try await all[0].engine.otherCopies().isEmpty)
    }

    @Test func startedRemovalContinuesAtItsList() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let care = NativeSyncCare(engine: all[0].engine) {}
        await care.continueRemoval()
        #expect(care.removal == nil)
        await care.startRemoval()
        #expect(care.pending != nil)
        care.closeRemoval()
        care.selected = [try await all[1].recordID()]
        care.withoutGrants = true
        await care.continueRemoval()
        guard case .list(let list) = care.removal else { Issue.record("no removal list"); return }
        #expect(list.devices.count == 1)
        #expect(care.selected.isEmpty)
        #expect(!care.withoutGrants)
    }

    @Test func kitCodesAndADismissedFailure() async throws {
        let (all, kit) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let code = try scene.code(kit)
        let check = try scene.crypto.copyCheck(of: kit)
        let care = NativeSyncCare(engine: all[0].engine) {}
        let codes = await care.codes(of: kit)
        #expect(codes?.kitCode.text == code)
        #expect(codes?.copyCheck == check)
        #expect(care.failure == nil)
        await care.makeRemoval()
        #expect(care.failure == .removalNotDone)
        care.clearFailure()
        #expect(care.failure == nil)
    }
}
