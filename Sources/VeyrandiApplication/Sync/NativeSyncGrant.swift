import CryptoKit
public import Foundation

public struct NativeSyncGrantKey: Hashable, Sendable {
    public let privateKey: Data
    public let publicKey: Data

    public init(privateKey: Data) throws {
        do {
            publicKey = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: privateKey).publicKey
                .rawRepresentation
        } catch { throw NativeSyncError.damaged }
        self.privateKey = privateKey
    }

    public var syncID: NativeSyncID { .init(publicKey: publicKey) }
}

extension NativeSyncGrantKey: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted grant key>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["key": "<redacted>"]) }
}

public struct NativeSyncMemberKey: Hashable, Sendable {
    public let seed: Data
    public let publicKey: Data

    public init(seed: Data) throws {
        do {
            publicKey = try XWingMLKEM768X25519.PrivateKey(seedRepresentation: seed, publicKey: nil).publicKey
                .rawRepresentation
        } catch { throw NativeSyncError.damaged }
        self.seed = seed
    }
}

extension NativeSyncMemberKey: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted member key>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["key": "<redacted>"]) }
}

public struct NativeSyncID: Hashable, Sendable, Codable {
    public let bytes: Data

    public init(publicKey: Data) { bytes = Data(SHA256.hash(data: publicKey).prefix(16)) }

    public init(bytes: Data) throws {
        guard bytes.count == 16 else { throw NativeSyncError.damaged }
        self.bytes = bytes
    }

    public init(from decoder: any Decoder) throws {
        try self.init(bytes: decoder.container(keyedBy: CodingKeys.self).decode(Data.self, forKey: .bytes))
    }

    public var recordID: UUID {
        bytes.withUnsafeBytes { UUID(uuid: $0.load(as: uuid_t.self)) }
    }

    public var grantName: String { "grant-" + bytes.map { String(format: "%02x", $0) }.joined() }

    public var text: String {
        let characters = Array(NativeSyncBase32.encode(bytes.prefix(10), count: 16))
        return stride(from: 0, to: 16, by: 4).map { String(characters[$0..<$0 + 4]) }.joined(separator: "-")
    }
}

public struct NativeSyncGrant: Hashable, Sendable, Codable {
    public let encapsulatedKey: Data
    public let sealed: Data

    public init(encapsulatedKey: Data, sealed: Data) {
        self.encapsulatedKey = encapsulatedKey
        self.sealed = sealed
    }

    public var digest: Data { Data(SHA256.hash(data: encapsulatedKey + sealed)) }
}

public struct NativeSyncKitCode: Sendable {
    public static let length = 10
    public let characters: String

    public init(bits: Data) throws {
        guard bits.count >= 7 else { throw NativeSyncError.damaged }
        characters = NativeSyncBase32.encode(bits, count: Self.length)
    }

    public init(text: String) throws {
        guard let normalized = NativeSyncBase32.normalized(text), normalized.count == Self.length else {
            throw NativeSyncError.wrongRecoveryKit
        }
        characters = normalized
    }

    public var text: String { String(characters.prefix(5)) + "-" + String(characters.suffix(5)) }

    public func matches(_ other: Self) -> Bool {
        Array(characters.utf8).enumerated().reduce(UInt8(0)) { result, pair in
            result | (pair.element ^ Array(other.characters.utf8)[pair.offset])
        } == 0
    }
}

public struct NativeSyncCopyCheck: Hashable, Sendable {
    public static let length = 8
    public let text: String

    public init(bits: Data) throws {
        guard bits.count >= 5 else { throw NativeSyncError.damaged }
        text = NativeSyncBase32.encode(bits, count: Self.length)
    }
}

public struct NativeSyncParentKey: Hashable, Sendable, Codable {
    public static let limit = 48
    public let salt: Data
    public let key: Data

    public init(salt: Data, key: Data) throws {
        guard salt.count == 32, key.count == 32 else { throw NativeSyncError.damaged }
        self.salt = salt
        self.key = key
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(salt: container.decode(Data.self, forKey: .salt), key: container.decode(Data.self, forKey: .key))
    }

    public static func parentList(
        others: [Self], last: Self?, left: [Self], carriedOfLast: [Self], carriedOfOthers: [Self]
    ) -> [Self] {
        var seen: Set<Data> = []
        let ordered = (others + (last.map { [$0] } ?? []) + left + carriedOfLast + carriedOfOthers).filter {
            seen.insert($0.salt).inserted
        }
        return Array(ordered.prefix(limit))
    }
}

extension NativeSyncParentKey: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted parent key>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["salt": salt]) }
}

public struct NativeSyncParentProof: Hashable, Sendable, Codable {
    public let salt: Data
    public let proof: Data

    public init(salt: Data, proof: Data) throws {
        guard salt.count == 32, proof.count == 32 else { throw NativeSyncError.damaged }
        self.salt = salt
        self.proof = proof
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            salt: container.decode(Data.self, forKey: .salt), proof: container.decode(Data.self, forKey: .proof))
    }
}

enum NativeSyncBase32 {
    static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    static func encode(_ data: Data, count: Int) -> String {
        let bits = data.flatMap { byte in (0..<8).reversed().map { (byte >> $0) & 1 } }
        return String(
            (0..<count).map { index in
                alphabet[bits[index * 5..<index * 5 + 5].reduce(0) { Int($0) << 1 | Int($1) }]
            })
    }

    static func normalized(_ text: String) -> String? {
        var result = ""
        for character in text.uppercased() where character != "-" && !character.isWhitespace {
            switch character {
            case "O": result.append("0")
            case "I", "L": result.append("1")
            default:
                guard alphabet.contains(character) else { return nil }
                result.append(character)
            }
        }
        return result
    }
}
