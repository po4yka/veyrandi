import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct CryptoKitSyncKitTests {
    private let crypto = CryptoKitSyncCrypto()
    private let space = SpaceID(
        UUID(uuid: (0x6F, 0x96, 0x19, 0xFF, 0x8B, 0x86, 0xD0, 0x11, 0xB4, 0x2D, 0x00, 0xC0, 0x4F, 0xC9, 0x64, 0xFF)))

    private var fixedKit: NativeSyncRecoveryKit {
        get throws { try .init(spaceID: space, code: Data(1...32)) }
    }

    private func salt() -> Data { Data((0..<32).map { _ in UInt8.random(in: 0...255) }) }

    @Test func aGrantOpensOnlyWithTheKeyOfItsDevice() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let device = try crypto.newGrantKey()
        let other = try crypto.newGrantKey()
        let copy = salt()
        let grant = try crypto.sealGrant(kit, to: device.publicKey, salt: copy)
        #expect(try crypto.openGrant(grant, with: device, salt: copy, spaceID: space) == kit)
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openGrant(grant, with: other, salt: copy, spaceID: space)
        }
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openGrant(grant, with: device, salt: salt(), spaceID: space)
        }
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openGrant(grant, with: device, salt: copy, spaceID: SpaceID())
        }
    }

    @Test func aGrantForAnotherSyncIDDoesNotOpen() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let device = try crypto.newGrantKey()
        let copy = salt()
        let grant = try crypto.sealGrant(
            kit, to: device.publicKey, salt: copy, syncID: try crypto.newGrantKey().syncID)
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openGrant(grant, with: device, salt: copy, spaceID: space)
        }
    }

    @Test func aSyncIDIsTheHashOfThePublicKey() throws {
        let id = NativeSyncID(publicKey: Data(0..<32))
        #expect(id.text == "CC6W-TAB6-RGSP-D48J")
        let key = try crypto.newGrantKey()
        #expect(try NativeSyncGrantKey(privateKey: key.privateKey) == key)
        #expect(key.syncID == NativeSyncID(publicKey: key.publicKey))
        #expect(key.syncID.recordID != (try crypto.newGrantKey()).syncID.recordID)
    }

    @Test func aFixedKitGivesAFixedCodeAndCopyCheck() throws {
        #expect(try crypto.kitCode(of: fixedKit).text == "KSWRZ-401S7")
        #expect(try crypto.copyCheck(of: fixedKit).text == "ENV8GC2P")
    }

    @Test func pbkdf2GivesThePublishedValues() throws {
        let short = try CryptoKitSyncCrypto.pbkdf2(Data("passwd".utf8), salt: Data("salt".utf8), rounds: 1, count: 64)
        #expect(
            short.map { String(format: "%02x", $0) }.joined()
                == "55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc"
                + "49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783")
        let long = try CryptoKitSyncCrypto.pbkdf2(
            Data("Password".utf8), salt: Data("NaCl".utf8), rounds: 80_000, count: 64)
        #expect(
            long.map { String(format: "%02x", $0) }.joined()
                == "4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56"
                + "a1d425a1225833549adb841b51c9b3176a272bdebba1d078478f62b397f33c8d")
    }

    @Test func kitCodeWithTheKit() throws {
        let first = try crypto.newRecoveryKit(spaceID: space)
        let second = try crypto.newRecoveryKit(spaceID: space)
        let code = try crypto.kitCode(of: first)
        #expect(try crypto.copyCheck(of: first) != crypto.copyCheck(of: second))
        #expect(code.text.count == 11)
        #expect(try code.matches(NativeSyncKitCode(text: code.text.lowercased())))
        #expect(try !code.matches(crypto.kitCode(of: second)))
    }

    @Test func copyCheckIsNoInput() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let check = try crypto.copyCheck(of: kit)
        #expect(throws: NativeSyncError.wrongRecoveryKit) { try NativeSyncKitCode(text: check.text) }
        #expect(try !crypto.kitCode(of: kit).matches(NativeSyncKitCode(text: check.text + "00")))
    }

    @Test func kitCodeInputIgnoresCaseSpacesAndLookAlikes() throws {
        #expect(try NativeSyncKitCode(text: " ksw rz-4o1s7 ").characters == "KSWRZ401S7")
        #expect(try NativeSyncKitCode(text: "KSWRZ-4OIS7").characters == "KSWRZ401S7")
        #expect(throws: NativeSyncError.wrongRecoveryKit) { try NativeSyncKitCode(text: "KSWRZ-401SU") }
    }

    @Test func eachKitValueHasItsOwnLabel() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let values = try [
            crypto.kitMark(of: kit), crypto.parentKey(of: kit, salt: salt()).key, crypto.ownerPartKey(of: kit).bytes,
            crypto.termsKey(of: kit).bytes, kit.code,
        ]
        #expect(Set(values).count == values.count)
        #expect(crypto.kitMark(of: kit) != crypto.kitMark(of: try .init(spaceID: SpaceID(), code: kit.code)))
    }

    @Test func theRawKitDoesNotOpenAnOwnerPartAndTheRawSecretDoesNotOpenTheTerms() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let header = NativeSyncHeader(spaceID: space, objectID: UUID(), format: "veyrandi-share-owner-1")
        let owner = try crypto.seal(Data("owner".utf8), header: header, key: crypto.ownerPartKey(of: kit))
        #expect(try crypto.open(owner, key: crypto.ownerPartKey(of: kit)) == Data("owner".utf8))
        #expect(throws: NativeSyncError.damaged) { try crypto.open(owner, key: .init(bytes: kit.code)) }
        let secret = try crypto.newRecoveryKit(spaceID: space)
        let terms = try crypto.seal(Data("terms".utf8), header: header, key: crypto.termsKey(of: secret))
        #expect(throws: NativeSyncError.damaged) { try crypto.open(terms, key: .init(bytes: secret.code)) }
        #expect(throws: NativeSyncError.damaged) { try crypto.open(terms, key: crypto.ownerPartKey(of: secret)) }
    }

    @Test func aParentProofFitsOneCopyOneParentAndOneKit() throws {
        let parentKit = try crypto.newRecoveryKit(spaceID: space)
        let newKit = try crypto.newRecoveryKit(spaceID: space)
        let parent = try crypto.parentKey(of: parentKit, salt: salt())
        let copy = salt()
        let mark = crypto.kitMark(of: newKit)
        let proof = try crypto.parentProof(parent, copySalt: copy, kitMark: mark, spaceID: space)
        #expect(crypto.isValid(proof, parent: parent, copySalt: copy, kitMark: mark, spaceID: space))
        #expect(!crypto.isValid(proof, parent: parent, copySalt: salt(), kitMark: mark, spaceID: space))
        let otherSalt = try NativeSyncParentKey(salt: salt(), key: parent.key)
        #expect(!crypto.isValid(proof, parent: otherSalt, copySalt: copy, kitMark: mark, spaceID: space))
        let moved = try NativeSyncParentProof(salt: otherSalt.salt, proof: proof.proof)
        #expect(!crypto.isValid(moved, parent: otherSalt, copySalt: copy, kitMark: mark, spaceID: space))
        #expect(
            !crypto.isValid(
                proof, parent: parent, copySalt: copy, kitMark: crypto.kitMark(of: parentKit), spaceID: space))
        let otherParent = try crypto.parentKey(of: try crypto.newRecoveryKit(spaceID: space), salt: parent.salt)
        #expect(!crypto.isValid(proof, parent: otherParent, copySalt: copy, kitMark: mark, spaceID: space))
        #expect(!crypto.isValid(proof, parent: parent, copySalt: copy, kitMark: mark, spaceID: SpaceID()))
    }

    @Test func carriedKeysOpenOnlyUnderTheirKitAndSalt() throws {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let copy = salt()
        let keys = try (0..<3).map { _ in
            try crypto.parentKey(of: crypto.newRecoveryKit(spaceID: space), salt: salt())
        }
        let sealed = try crypto.sealCarried(keys, salt: copy, with: kit)
        #expect(try crypto.openCarried(sealed, salt: copy, with: kit) == keys)
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openCarried(sealed, salt: copy, with: crypto.newRecoveryKit(spaceID: space))
        }
        #expect(throws: NativeSyncError.wrongRecoveryKit) { try crypto.openCarried(sealed, salt: salt(), with: kit) }
    }

    @Test func aDecodedValueOfTheWrongLengthIsRefused() throws {
        let short = try JSONEncoder().encode(["salt": Data(count: 31), "key": Data(count: 32)])
        #expect(throws: NativeSyncError.damaged) { try JSONDecoder().decode(NativeSyncParentKey.self, from: short) }
        let proof = try JSONEncoder().encode(["salt": Data(count: 32), "proof": Data(count: 16)])
        #expect(throws: NativeSyncError.damaged) { try JSONDecoder().decode(NativeSyncParentProof.self, from: proof) }
        let id = try JSONEncoder().encode(["bytes": Data(count: 15)])
        #expect(throws: NativeSyncError.damaged) { try JSONDecoder().decode(NativeSyncID.self, from: id) }
    }

    @Test func aFullParentListKeepsTheOtherCopiesAndTheLastCopy() throws {
        func keys(_ count: Int) throws -> [NativeSyncParentKey] {
            try (0..<count).map { _ in try NativeSyncParentKey(salt: salt(), key: salt()) }
        }
        let others = try keys(8)
        let last = try keys(1)[0]
        let left = try keys(30)
        let carried = try keys(20)
        let derivedAgain = try NativeSyncParentKey(salt: carried[0].salt, key: salt())
        let list = NativeSyncParentKey.parentList(
            others: others, last: last, left: left + [derivedAgain], carriedOfLast: carried,
            carriedOfOthers: try keys(5))
        #expect(list.count == NativeSyncParentKey.limit)
        #expect(Array(list.prefix(9)) == others + [last])
        #expect(Array(list[9..<39]) == left)
        #expect(list[39] == derivedAgain)
        #expect(Array(list.suffix(8)) == Array(carried[1..<9]))
        let duplicate = NativeSyncParentKey.parentList(
            others: [], last: last, left: [last], carriedOfLast: [], carriedOfOthers: [])
        #expect(duplicate == [last])
    }
}
