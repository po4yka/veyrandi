import Foundation
import VeyrandiCore

extension LedgerAgentReceipt {
    init(grant: UUID, operation: UUID, events: [EntityID<LedgerEvent>], ledger: LedgerBook) throws {
        let ids = Set(events)
        let rows = NativeAgentRecordRows(ledger)
        let records = NativeAgentJSON.array(ledger.events.filter { ids.contains($0.id) }.map(rows.row))
        let group = ledger.trash.first { $0.group.removalCommand.id.rawValue == operation }
        self.init(grantID: grant, records: try records.encoded(), trashGroupID: group?.group.id.rawValue)
    }

    func response(status: String, operation: UUID) throws(NativeAgentToolError) -> NativeAgentJSON {
        let rows: NativeAgentJSON
        do {
            rows = try JSONDecoder().decode(NativeAgentJSON.self, from: records)
        } catch {
            throw NativeAgentToolError(.unavailable, "The stored result could not be read.")
        }
        guard rows.items != nil else {
            throw NativeAgentToolError(.unavailable, "The stored result could not be read.")
        }
        var fields: [String: NativeAgentJSON] = [
            "status": .string(status), "operation": NativeAgentValue.id(operation), "records": rows,
        ]
        if let trashGroupID { fields["trashGroup"] = NativeAgentValue.id(trashGroupID) }
        return .object(fields)
    }

    static func from(_ proposal: NativeAgentProposal) throws(NativeAgentToolError) -> Self {
        struct Stored: Decodable {
            let agentReceipt: LedgerAgentReceipt
        }
        let value: Stored
        do {
            value = try JSONDecoder().decode(Stored.self, from: proposal.command)
        } catch {
            throw NativeAgentToolError(.unavailable, "The stored proposal result could not be read.")
        }
        guard value.agentReceipt.grantID == proposal.grant else {
            throw NativeAgentToolError(.unavailable, "The stored proposal result could not be read.")
        }
        return value.agentReceipt
    }
}

struct NativeAgentUnchanged: Codable {
    let grant: UUID
    let digest: String
}

struct NativeAgentOperationFiles {
    let folder: URL
    private let locked: NativeAgentLockedAccess

    init(book: NativeAgentBook) {
        let automation = book.proposals.folder.deletingLastPathComponent()
        locked = NativeAgentLockedAccess(folder: automation)
        folder = automation.appending(path: "AgentOperations").appending(path: book.space.rawValue.uuidString)
    }

    var lockURL: URL { folder.appending(path: "writes.lock") }

    func unchanged(_ operation: UUID) throws(NativeAgentToolError) -> NativeAgentUnchanged? {
        do {
            return try JSONDecoder().decode(NativeAgentUnchanged.self, from: Data(contentsOf: file(operation)))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        } catch {
            throw NativeAgentToolError(.unavailable, "The stored result could not be read.")
        }
    }

    func record(_ receipt: NativeAgentUnchanged, for operation: UUID) throws(NativeAgentToolError) {
        do {
            var directory = folder
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            try locked.write(JSONEncoder().encode(receipt), to: file(operation))
        } catch {
            throw NativeAgentToolError(.unavailable, "The result of the unchanged request could not be saved.")
        }
    }

    private func file(_ operation: UUID) -> URL { folder.appending(path: "\(operation.uuidString).json") }
}
