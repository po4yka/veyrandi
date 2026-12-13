public import Foundation

public struct NativeSyncQuestion: Hashable, Sendable {
    public let reason: NativeSyncStop.Reason
    public let entered: Date?
    public let stops: Int

    public var laterGrant: Bool { reason == .laterGrant }
}

enum NativeSyncAccountCheck {
    case own
    case notice(NativeSyncNotice)
    case stop(NativeSyncStop.Reason)
}

struct NativeSyncZoneScan {
    var later: [NativeSyncRefusedZone] = []
    var others: [NativeSyncOtherCopy] = []
    var many = false
    var next = 0
}

extension NativeSyncEngine {
    public func question() async throws -> NativeSyncQuestion? {
        guard let vault = try await services.keys.vault(spaceID: spaceID), let stop = vault.stop else { return nil }
        return .init(reason: stop.reason, entered: vault.lastCopy?.entered, stops: vault.stops)
    }

    public func answerNo() async throws { try await queue.run { try await self.enrollment.answeredNo() } }

    public func writeKeyRecords() async throws { try await queue.run { try await self.enrollment.wroteKeyRecords() } }

    public func otherCopies() async throws -> [NativeSyncOtherCopy] {
        try await queue.run {
            guard let vault = try await self.services.keys.vault(spaceID: self.spaceID) else { return [] }
            return try await self.enrollment.scannedZones(vault: vault, offset: 0, limit: nil).others
        }
    }

    public func refuseOtherCopy(_ copy: NativeSyncOtherCopy) async throws {
        try await queue.run {
            guard var vault = try await self.services.keys.vault(spaceID: self.spaceID),
                case .record(let zone) = try await self.services.transport.zoneKeyRecord(
                    salt: copy.salt, spaceID: self.spaceID)
            else { return }
            let grant = try await self.enrollment.ownGrant(salt: copy.salt)
            vault.refuse(zone: .init(zone: zone.generation, recordHash: zone.digest, grantHash: grant?.digest))
            try await self.services.keys.write(vault)
        }
    }

}
