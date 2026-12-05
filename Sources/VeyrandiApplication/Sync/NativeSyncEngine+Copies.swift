import Foundation

extension NativeSyncEngine {
    public func earlierCopies() async throws -> Int { try await queue.run { try await self.earlierZones().count } }

    public func deleteEarlierCopies() async throws {
        try await queue.run {
            try await self.services.transport.deleteZones(salts: try await self.earlierZones(), spaceID: self.spaceID)
        }
    }

    public func eachCopy() async throws -> Int {
        try await queue.run { try await self.services.transport.zoneSalts(spaceID: self.spaceID).count }
    }

    public func deleteEachCopy() async throws {
        try await queue.run {
            let salts = try await self.services.transport.zoneSalts(spaceID: self.spaceID)
            try await self.services.transport.deleteZones(salts: salts, spaceID: self.spaceID)
            try await self.endPendingRemoval()
        }
    }

    private func earlierZones() async throws -> [Data] {
        guard let vault = try await services.keys.vault(spaceID: spaceID) else { return [] }
        let earlier = Set(vault.leftCopies.map(\.salt) + vault.otherCopies)
            .subtracting([vault.lastCopy?.salt].compactMap(\.self))
        return try await services.transport.zoneSalts(spaceID: spaceID).filter(earlier.contains)
    }
}
