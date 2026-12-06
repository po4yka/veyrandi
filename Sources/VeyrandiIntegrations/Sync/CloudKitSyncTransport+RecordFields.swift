#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension CloudKitSyncTransport {
        static func entryID(_ spaceID: SpaceID) -> CKRecord.ID {
            .init(recordName: "book-" + spaceID.rawValue.uuidString)
        }

        static let zoneKeyName = "key"
        static let zoneKeyType = "SyncZoneKey"

        static func account(_ entry: CKRecord) throws -> NativeSyncAccountRecord {
            guard let raw = entry["phase"] as? String, let phase = NativeSyncPhase(rawValue: raw) else {
                throw NativeSyncError.damaged
            }
            return .init(key: try key(in: entry), phase: phase, version: systemFields(entry))
        }

        static func systemFields(_ record: CKRecord) -> Data {
            let coder = NSKeyedArchiver(requiringSecureCoding: true)
            record.encodeSystemFields(with: coder)
            coder.finishEncoding()
            return coder.encodedData
        }

        static func restored(_ version: Data) throws -> CKRecord {
            let coder = try NSKeyedUnarchiver(forReadingFrom: version)
            coder.requiresSecureCoding = true
            defer { coder.finishDecoding() }
            guard let record = CKRecord(coder: coder) else { throw NativeSyncError.damaged }
            return record
        }

        static func zoneKey(in record: CKRecord, salt: Data) throws -> NativeSyncZoneKeyRecord {
            guard record["format"] as? String == NativeSyncKeyRecord.zoneFormat, let value = record["value"] as? Data
            else { throw NativeSyncError.damaged }
            let decoded: NativeSyncZoneKeyRecord
            do { decoded = try JSONDecoder().decode(NativeSyncZoneKeyRecord.self, from: value) } catch {
                throw NativeSyncError.damaged
            }
            guard decoded.salt == salt else { throw NativeSyncError.damaged }
            return decoded
        }

        static func zone(_ spaceID: SpaceID, salt: Data) -> CKRecordZone.ID {
            zone(spaceID, generation: NativeSyncKeyRecord(salt: salt, sealed: Data()).generation)
        }

        static func salt(of zone: CKRecordZone.ID, spaceID: SpaceID) -> Data? {
            let prefix = "book-" + spaceID.rawValue.uuidString + "-"
            guard zone.zoneName.hasPrefix(prefix) else { return nil }
            let hex = Array(zone.zoneName.dropFirst(prefix.count).utf8)
            guard hex.count == 64 else { return nil }
            var bytes = Data()
            for index in stride(from: 0, to: 64, by: 2) {
                guard let pair = String(bytes: hex[index..<index + 2], encoding: .utf8),
                    let byte = UInt8(pair, radix: 16)
                else { return nil }
                bytes.append(byte)
            }
            return Self.zone(spaceID, salt: bytes).zoneName == zone.zoneName ? bytes : nil
        }

        static func retire(_ entry: CKRecord, generation: String) throws -> Bool {
            guard try key(in: entry)?.generation == generation else { return false }
            entry["phase"] = NativeSyncPhase.retired.rawValue
            entry["salt"] = nil
            entry["sealed"] = nil
            return true
        }

        static func key(in entry: CKRecord) throws -> NativeSyncKeyRecord? {
            guard let raw = entry["phase"] as? String, let phase = NativeSyncPhase(rawValue: raw) else {
                throw NativeSyncError.damaged
            }
            if phase == .retired { return nil }
            guard let salt = entry["salt"] as? Data, salt.count == 32, let sealed = entry["sealed"] as? Data
            else { throw NativeSyncError.damaged }
            return .init(salt: salt, sealed: sealed)
        }
    }
#endif
