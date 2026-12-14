import CryptoKit
import Foundation
import Testing

@testable import VeyrandiApplication

struct CommandFingerprintTests {
    private static func previousDigest(_ values: [String]) throws -> String {
        SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    @Test func pinsDigestOfStringArray() throws {
        #expect(
            try CommandFingerprint.digest(["a/b", "1.50"])
                == "54600067ee6ee7e5d88f88dd58ecc30c8eb8c832bdf0a76f08607dc371dd3efc")
    }

    @Test func matchesPreviousExpression() throws {
        let values: [[String]] = [
            [], [""], ["a/b", "1.50"], ["Ünïcödé", "line\nbreak", "quote\"", "tab\t", "\u{1F}"],
            ["6F1C2A3B-0000-4000-8000-000000000001", "-0.000000001", String(1.0e-7)],
            ["{\"nested\":[1,2]}", "<&>", String(reflecting: Optional("x")), String(reflecting: String?.none)],
        ]
        for value in values {
            #expect(try CommandFingerprint.digest(value) == Self.previousDigest(value))
        }
    }

    @Test func dependsOnOrderAndBoundaries() throws {
        #expect(try CommandFingerprint.digest(["a", "b"]) != CommandFingerprint.digest(["b", "a"]))
        #expect(try CommandFingerprint.digest(["ab"]) != CommandFingerprint.digest(["a", "b"]))
    }
}
