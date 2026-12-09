#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiIntegrations
    import VeyrandiPersistence

    enum NativeSyncSyntheticScene {
        enum Stage: String {
            case remover, bystander, twoCopies, notice
        }

        static let argument = "-native-test-sync-care"

        static var stage: Stage? {
            let arguments = ProcessInfo.processInfo.arguments
            let value =
                arguments.firstIndex(of: argument).flatMap { arguments.dropFirst($0 + 1).first }
                ?? ProcessInfo.processInfo.environment["VEYRANDI_TEST_SYNC_CARE"]
            return value.flatMap(Stage.init(rawValue:))
        }

        private static let cloud = NativeSyncMemoryCloud()
        private static let names = ["Synthetic iPhone", "Synthetic iPad", "Synthetic Mac"]

        static func engine(
            spaceID: SpaceID, ledger: SwiftDataLedgerRepository?, root: URL, deviceID: UUID, name: String
        ) -> NativeSyncEngine {
            NativeSyncEngine(
                spaceID: spaceID,
                services: .init(
                    ledger: ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: NativeSyncMemoryKeys(),
                    state: NativeSyncStateDisk(root: root), device: .init(id: deviceID, name: name)), now: Date.init)
        }

        static func prepare(_ engine: NativeSyncEngine, stage: Stage) async throws -> String? {
            let kit = try await engine.enable()
            _ = try await engine.sync()
            var peers: [Peer] = []
            for name in names {
                let peer = try Peer(spaceID: engine.spaceID, name: name)
                try await peer.engine.join(kit)
                _ = try await peer.engine.sync()
                peers.append(peer)
            }
            _ = try await engine.sync()
            switch stage {
            case .remover:
                return nil
            case .bystander:
                let earlier = await cloud.currentZone()
                _ = try await peers[0].engine.startRemoval()
                let made = try await peers[0].engine.makeRemoval(
                    removing: [try await peers[1].recordID()], grants: true)
                _ = try await peers[0].engine.completeRemoval()
                await cloud.restore(earlier)
                await stop(engine)
                return made.kitCode.text
            case .twoCopies:
                _ = try await engine.startRemoval()
                _ = try await peers[1].engine.startRemoval()
                _ = try await engine.makeRemoval(removing: [try await peers[0].recordID()], grants: true)
                _ = try await engine.completeRemoval()
                _ = try await engine.sync()
                let second = try await peers[1].engine.makeRemoval(
                    removing: [try await peers[2].recordID()], grants: true)
                _ = try await peers[1].engine.completeRemoval()
                _ = try await peers[1].engine.sync()
                await stop(engine)
                return second.kitCode.text
            case .notice:
                let earlier = await cloud.accountKey()
                _ = try await peers[0].engine.startRemoval()
                let made = try await peers[0].engine.makeRemoval(
                    removing: [try await peers[1].recordID()], grants: true)
                _ = try await peers[0].engine.completeRemoval()
                _ = try await engine.enterCopy(.code(made.kitCode.text))
                await cloud.setAccountKey(earlier)
                await stop(engine)
                return nil
            }
        }

        private static func stop(_ engine: NativeSyncEngine) async {
            do { _ = try await engine.sync() } catch {}
        }

        private struct Peer {
            let engine: NativeSyncEngine
            let keys = NativeSyncMemoryKeys()

            init(spaceID: SpaceID, name: String) throws {
                let root = FileManager.default.temporaryDirectory.appending(path: "sync-peer-\(UUID().uuidString)")
                try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
                let ledger = try SwiftDataLedgerRepository(
                    storeURL: root.appending(path: "ledger.sqlite"), spaceID: spaceID,
                    localOwner: try LocalIdentity(displayName: name), syncRoot: root, clock: Date.init)
                engine = NativeSyncEngine(
                    spaceID: spaceID,
                    services: .init(
                        ledger: ledger, transport: NativeSyncSyntheticScene.cloud, crypto: CryptoKitSyncCrypto(),
                        keys: keys, state: NativeSyncStateDisk(root: root), device: .init(id: UUID(), name: name)),
                    now: Date.init)
            }

            func recordID() async throws -> UUID {
                guard let key = await keys.grantKey(spaceID: engine.spaceID) else {
                    throw NativeSyncError.missingKey
                }
                return key.syncID.recordID
            }
        }
    }

    actor NativeSyncMemoryKeys: NativeSyncKeyStore {
        private var vaults: [SpaceID: NativeSyncVault] = [:]
        private var grants: [SpaceID: NativeSyncGrantKey] = [:]
        private var removals: [SpaceID: NativeSyncPendingRemoval] = [:]

        func vault(spaceID: SpaceID) -> NativeSyncVault? { vaults[spaceID] }
        func write(_ vault: NativeSyncVault) throws {
            guard vault.counter == vaults[vault.spaceID]?.counter ?? 0 else { throw NativeSyncError.operationConflict }
            var next = vault
            next.counter = (vaults[vault.spaceID]?.counter ?? 0) + 1
            vaults[vault.spaceID] = next
        }
        func removeVault(spaceID: SpaceID) { vaults[spaceID] = nil }
        func grantKey(spaceID: SpaceID) -> NativeSyncGrantKey? { grants[spaceID] }
        func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) { grants[spaceID] = key }
        func removeGrantKey(spaceID: SpaceID) { grants[spaceID] = nil }
        func pendingRemoval(spaceID: SpaceID) -> NativeSyncPendingRemoval? { removals[spaceID] }
        func savePendingRemoval(_ removal: NativeSyncPendingRemoval, spaceID: SpaceID) { removals[spaceID] = removal }
        func removePendingRemoval(spaceID: SpaceID) { removals[spaceID] = nil }
    }

    actor NativeSyncMemoryCloud: NativeSyncTransport {
        private struct Zone {
            var key: NativeSyncZoneKeyRecord?
            var grants: [String: NativeSyncGrant] = [:]
        }

        private let account = "synthetic"
        private var key: NativeSyncKeyRecord?
        private var phase: NativeSyncPhase?
        private var version = 0
        private var zones: [Data: Zone] = [:]
        private var dataSalt: Data?
        private var change = 0
        private var buckets: [Data: [UUID: (envelope: NativeSyncEnvelope, change: Int)]] = [:]

        private func bucket(_ salt: Data?) -> Data { salt ?? dataSalt ?? Data() }
        private var hasZone: Bool { dataSalt.map { zones[$0] != nil } ?? true }
        private func holds(_ salt: Data?) -> Bool { salt.map { zones[$0] != nil } ?? hasZone }

        func currentZone() -> (salt: Data, key: NativeSyncZoneKeyRecord?)? {
            dataSalt.flatMap { salt in zones[salt].map { (salt, $0.key) } }
        }
        func restore(_ zone: (salt: Data, key: NativeSyncZoneKeyRecord?)?) {
            guard let zone, zones[zone.salt] == nil else { return }
            zones[zone.salt] = Zone(key: zone.key)
        }

        func accountKey() -> NativeSyncKeyRecord? { key }
        func setAccountKey(_ record: NativeSyncKeyRecord?) {
            key = record
            version += 1
        }

        func accountAvailable() -> Bool { true }
        func accountIdentity() -> String? { account }
        func accountKeyRecord(spaceID: SpaceID) -> NativeSyncAccountRecord? {
            phase.map { .init(key: key, phase: $0, version: Data(String(version).utf8)) }
        }
        func saveAccountKeyRecord(
            _ record: NativeSyncKeyRecord, phase next: NativeSyncPhase, over read: NativeSyncAccountRecord?,
            spaceID: SpaceID
        ) throws {
            guard read?.version == phase.map({ _ in Data(String(version).utf8) }) else {
                throw NativeSyncError.keyRecordChanged
            }
            key = record
            phase = next
            version += 1
        }
        func zoneSalts(spaceID: SpaceID) -> [Data] { Array(zones.keys) }
        func makeZone(salt: Data, spaceID: SpaceID) {
            if zones[salt] == nil {
                zones[salt] = Zone()
                buckets[salt] = [:]
            }
            dataSalt = salt
        }
        func zoneKeyRecord(salt: Data, spaceID: SpaceID) -> NativeSyncZoneRead {
            guard let zone = zones[salt] else { return .noZone }
            return zone.key.map(NativeSyncZoneRead.record) ?? .noRecord
        }
        func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) throws {
            guard zones[record.salt] != nil else { throw NativeSyncError.cloudCopyRemoved }
            guard zones[record.salt]?.key == nil else { throw NativeSyncError.keyRecordChanged }
            zones[record.salt]?.key = record
        }
        func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) -> NativeSyncGrant? {
            zones[salt]?.grants[syncID.grantName]
        }
        func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) throws {
            guard zones[salt] != nil else { throw NativeSyncError.cloudCopyRemoved }
            zones[salt]?.grants[syncID.grantName] = grant
        }
        func deleteZones(salts: [Data], spaceID: SpaceID) {
            for salt in salts {
                zones[salt] = nil
                buckets[salt] = nil
            }
        }
        func upload(_ values: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) throws -> NativeSyncUpload {
            guard holds(salt) else { throw NativeSyncError.cloudCopyRemoved }
            var written: Set<UUID> = []
            var changed: Set<UUID> = []
            for value in values {
                let id = value.header.objectID
                if value.header.format == NativeSyncHeader.format, buckets[bucket(salt)]?[id] != nil {
                    changed.insert(id)
                    continue
                }
                try write(value, salt: salt)
                written.insert(id)
            }
            return .init(written: written, changed: changed)
        }
        private func write(_ value: NativeSyncEnvelope, salt: Data?) throws {
            change += 1
            let creator = buckets[bucket(salt)]?[value.header.objectID]?.envelope.creator ?? account
            let written = try NativeSyncEnvelope(
                header: value.header, sealed: value.sealed, creator: creator, writer: account)
            buckets[bucket(salt), default: [:]][value.header.objectID] = (written, change)
        }
        func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) -> NativeSyncStored? {
            buckets[bucket(salt)]?[objectID].map {
                .init(envelope: $0.envelope, version: Data(String($0.change).utf8))
            }
        }
        func replace(_ value: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
            throws -> Bool
        {
            guard self.stored(value.header.objectID, salt: salt, spaceID: spaceID)?.version == stored?.version else {
                return false
            }
            try write(value, salt: salt)
            return true
        }
        func fetch(salt: Data?, spaceID: SpaceID, after token: Data?) throws
            -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
        {
            guard holds(salt) else { throw NativeSyncError.cloudCopyRemoved }
            let since = token.flatMap { String(bytes: $0, encoding: .utf8) }.flatMap { Int($0) } ?? 0
            let changed = (buckets[bucket(salt)] ?? [:]).values.filter { $0.change > since }
                .sorted { $0.change < $1.change }.map(\.envelope)
            return (changed, [], Data(String(change).utf8))
        }
        func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) throws {
            guard account == target.account else { throw NativeSyncCopyFailure.denied }
            guard let current = key, current.generation == target.generation else { return }
            zones[current.salt] = nil
            buckets[current.salt] = nil
            key = nil
            phase = .retired
            version += 1
        }
        func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) -> Bool {
            let generation = dataSalt.map { NativeSyncKeyRecord(salt: $0, sealed: Data()).generation }
            return (hasZone && generation == target.generation)
                || (includingRecoveryKey && key?.generation == target.generation)
        }
    }
#endif
