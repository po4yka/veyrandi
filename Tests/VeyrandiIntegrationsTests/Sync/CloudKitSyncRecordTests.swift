#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiIntegrations

    struct CloudKitSyncRecordTests {
        private typealias Transport = CloudKitSyncTransport
        private let space = SpaceID(UUID(uuidString: "6F1C2E9A-4B7D-4E21-9A35-0C8D5B3F7A10")!)
        private let salt = Data((0..<32).map { UInt8($0) })

        private func entry(phase: String?, salt: Data? = nil, sealed: Data? = Data([7, 8])) -> CKRecord {
            let record = CKRecord(recordType: "SyncKey", recordID: Transport.entryID(space))
            record["phase"] = phase
            record["salt"] = salt ?? self.salt
            record["sealed"] = sealed
            return record
        }

        private func zoneRecord(_ value: NativeSyncZoneKeyRecord?, format: String? = NativeSyncKeyRecord.zoneFormat)
            throws -> CKRecord
        {
            let record = CKRecord(
                recordType: Transport.zoneKeyType,
                recordID: .init(recordName: Transport.zoneKeyName, zoneID: Transport.zone(space, salt: salt)))
            record["format"] = format
            record["value"] = try value.map { try JSONEncoder().encode($0) }
            return record
        }

        @Test func anActiveEntryGivesItsKeyRecordAndAVersionThatRestoresTheRecord() throws {
            let record = entry(phase: NativeSyncPhase.active.rawValue)
            let account = try Transport.account(record)
            #expect(account.phase == .active)
            #expect(account.key == NativeSyncKeyRecord(salt: salt, sealed: Data([7, 8])))
            let restored = try Transport.restored(account.version)
            #expect(restored.recordID == record.recordID)
            #expect(restored.recordType == record.recordType)
        }

        @Test func aRetiredEntryHasNoKeyRecord() throws {
            let account = try Transport.account(entry(phase: NativeSyncPhase.retired.rawValue))
            #expect(account.phase == .retired)
            #expect(account.key == nil)
        }

        @Test(arguments: [nil, "unknown"])
        func anEntryWithoutAKnownPhaseIsDamaged(phase: String?) {
            #expect(throws: NativeSyncError.damaged) { try Transport.account(entry(phase: phase)) }
        }

        @Test func anEntryWithAShortSaltOrNoSealedValueIsDamaged() {
            #expect(throws: NativeSyncError.damaged) {
                try Transport.key(in: entry(phase: "active", salt: Data(repeating: 1, count: 31)))
            }
            #expect(throws: NativeSyncError.damaged) { try Transport.key(in: entry(phase: "active", sealed: nil)) }
        }

        @Test func aVersionThatIsNotARecordIsRefused() {
            #expect(throws: (any Error).self) { try Transport.restored(Data([1, 2, 3])) }
        }

        @Test func aZoneKeyRecordReadsOnlyWithItsFormatAndSalt() throws {
            let value = NativeSyncZoneKeyRecord(salt: salt, sealed: Data([1]), parents: [], carried: Data())
            #expect(try Transport.zoneKey(in: try zoneRecord(value), salt: salt) == value)
            #expect(throws: NativeSyncError.damaged) {
                try Transport.zoneKey(in: try zoneRecord(value), salt: Data(repeating: 9, count: 32))
            }
            #expect(throws: NativeSyncError.damaged) {
                try Transport.zoneKey(in: try zoneRecord(value, format: "other"), salt: salt)
            }
            #expect(throws: NativeSyncError.damaged) { try Transport.zoneKey(in: try zoneRecord(nil), salt: salt) }
            let broken = try zoneRecord(nil)
            broken["value"] = Data("not json".utf8)
            #expect(throws: NativeSyncError.damaged) { try Transport.zoneKey(in: broken, salt: salt) }
        }

        @Test func aZoneNameGivesBackItsSaltOnlyForItsBook() {
            let zone = Transport.zone(space, salt: salt)
            #expect(Transport.salt(of: zone, spaceID: space) == salt)
            let other = SpaceID()
            #expect(Transport.salt(of: zone, spaceID: other) == nil)
            let prefix = "book-" + space.rawValue.uuidString + "-"
            let names = [
                prefix + "abc", prefix + String(repeating: "zz", count: 32), prefix + String(repeating: "AB", count: 32),
            ]
            for name in names {
                #expect(Transport.salt(of: .init(zoneName: name), spaceID: space) == nil, "\(name)")
            }
        }

        @Test func retireClearsTheKeyOnlyForItsGeneration() throws {
            let record = entry(phase: NativeSyncPhase.active.rawValue)
            #expect(try Transport.retire(record, generation: "other") == false)
            #expect(record["phase"] as? String == NativeSyncPhase.active.rawValue)
            #expect(try Transport.retire(record, generation: NativeSyncKeyRecord(salt: salt, sealed: Data()).generation))
            #expect(record["phase"] as? String == NativeSyncPhase.retired.rawValue)
            #expect(record["salt"] == nil)
            #expect(record["sealed"] == nil)
        }
    }
#endif
