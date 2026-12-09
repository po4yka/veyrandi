import CryptoKit
import Foundation

enum CommandFingerprint {
    static func digest(_ values: [String]) throws -> String {
        SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
