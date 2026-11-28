import CryptoKit
import Foundation
import Security
import VeyrandiApplication

enum ChatGPTPlanIdentity {
    struct Claims: Decodable {
        let iss: String
        let sub: String
        let email: String?
        let aud: Audience
        let azp: String?
        let exp: Double
        let nonce: String
    }

    enum Audience: Decodable {
        case values([String])
        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            do {
                self = .values([try container.decode(String.self)])
            } catch DecodingError.typeMismatch {
                self = .values(try container.decode([String].self))
            }
        }
    }

    static func verify(_ token: String, client: String, nonce: String, keys: Data, now: Date) throws -> Claims {
        struct Header: Decodable { let alg: String; let kid: String }
        struct Key: Decodable {
            let kty: String
            let kid: String
            let modulus: String?
            let exponent: String?
            let alg: String?
            let use: String?
            enum CodingKeys: String, CodingKey {
                case kty, kid, alg, use
                case modulus = "n"
                case exponent = "e"
            }
        }
        struct SetOfKeys: Decodable { let keys: [Key] }
        let parts = token.components(separatedBy: ".")
        let decoder = JSONDecoder()
        guard parts.count == 3, let headerData = decode(parts[0]), let payload = decode(parts[1]),
            let signature = decode(parts[2])
        else { throw NativeAIFailure.signInFailed }
        let header: Header
        do {
            header = try decoder.decode(Header.self, from: headerData)
        } catch {
            throw NativeAIFailure.signInFailed
        }
        guard header.alg == "RS256", !header.kid.isEmpty,
            let key = try decoder.decode(SetOfKeys.self, from: keys).keys.first(where: { $0.kid == header.kid }),
            key.kty == "RSA", key.use == nil || key.use == "sig", key.alg == nil || key.alg == "RS256",
            let modulus = key.modulus.flatMap(decode), modulus.count >= 256,
            let exponent = key.exponent.flatMap(decode),
            !exponent.isEmpty
        else { throw NativeAIFailure.signInFailed }
        let attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeyClass: kSecAttrKeyClassPublic,
        ]
        let der = field(0x30, integer(modulus) + integer(exponent))
        guard let rsa = SecKeyCreateWithData(der as CFData, attributes as CFDictionary, nil),
            SecKeyVerifySignature(
                rsa, .rsaSignatureMessagePKCS1v15SHA256, Data(parts.prefix(2).joined(separator: ".").utf8) as CFData,
                signature as CFData, nil)
        else { throw NativeAIFailure.signInFailed }
        let claims = try decoder.decode(Claims.self, from: payload)
        guard case .values(let audience) = claims.aud, audience.contains(client),
            (audience.count == 1 && claims.azp == nil) || claims.azp == client,
            claims.iss == "https://auth.openai.com", !claims.sub.isEmpty,
            claims.exp > now.timeIntervalSince1970, claims.nonce == nonce
        else { throw NativeAIFailure.signInFailed }
        return claims
    }

    static func encoded(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    static func random() -> String {
        var generator = SystemRandomNumberGenerator()
        return encoded(Data((0..<32).map { _ in UInt8.random(in: .min ... .max, using: &generator) }))
    }

    static func challenge(_ verifier: String) -> String { encoded(Data(SHA256.hash(data: Data(verifier.utf8)))) }

    private static func decode(_ value: String) -> Data? {
        let base = value.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        return Data(base64Encoded: base + String(repeating: "=", count: (4 - base.count % 4) % 4))
    }

    private static func integer(_ value: Data) -> Data {
        field(2, (value.first ?? 0) >= 128 ? Data([0]) + value : value)
    }

    private static func field(_ tag: UInt8, _ value: Data) -> Data {
        var size = value.count
        if size < 128 { return Data([tag, UInt8(size)]) + value }
        var length: [UInt8] = []
        while size > 0 {
            length.insert(UInt8(truncatingIfNeeded: size), at: 0)
            size >>= 8
        }
        return Data([tag, 128 + UInt8(length.count)] + length) + value
    }
}
