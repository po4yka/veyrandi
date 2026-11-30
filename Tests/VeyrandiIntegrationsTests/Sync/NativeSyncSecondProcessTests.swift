import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
@testable import VeyrandiPersistence

struct NativeSyncSecondProcessTests {
    @Test func openAppSendsTheCommitOfASecondProcess() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let mac = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Mac")
        let phone = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "iPhone")
        defer { mac.remove(); phone.remove() }
        try await mac.commit(records.setup, at: records.start)
        let kit = try await mac.engine.enable()
        _ = try await mac.engine.sync()
        try await phone.engine.join(NativeSyncRecoveryKit(text: kit.text))
        _ = try await phone.engine.sync()

        let owner = try await mac.ledger.read(spaceID: records.space).basis.principal
        let agent = try SwiftDataLedgerRepository(
            storeURL: mac.directory.appending(path: "ledger.sqlite"), spaceID: records.space,
            localOwner: LocalIdentity(id: owner, displayName: "Synthetic device owner"), syncRoot: mac.directory,
            clock: { NativeSyncRecords.clock })
        let read = try await agent.read(spaceID: records.space)
        let expense = try records.expense("9.75", note: "Synthetic agent expense")
        let command = try LedgerCommand(
            identity: .init(operationID: UUID(), payloadDigest: UUID().uuidString, expectedRevisions: []),
            operations: [.event(expense)], authorDeviceID: mac.deviceID)
        _ = try await agent.commit(command, expectedBasis: read.basis, at: records.start.addingTimeInterval(1))

        #expect(try await mac.book().events.map(\.id) == [expense.id])
        #expect(try await mac.engine.status().waitingEvents == [expense.id.rawValue])
        let status = try await mac.engine.sync()
        #expect(status.waitingCommands == 0)
        _ = try await phone.engine.sync()
        #expect(try await phone.book().events.map(\.id) == [expense.id])
    }
}
