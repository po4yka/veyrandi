import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeConnectorDecodedManifestTests {
    @Test func decodedInvalidOriginCannotEnterRegistry() throws {
        let valid = try ConnectorTestAdapter(id: "one").manifest
        let bytes = try JSONEncoder().encode(valid)
        let original = try #require(String(data: bytes, encoding: .utf8))
        let changed = original.replacingOccurrences(of: "https:", with: "http:")
        let malformed = try JSONDecoder().decode(NativeConnectorManifest.self, from: Data(changed.utf8))
        #expect(throws: (any Error).self) {
            try NativeConnectorRegistry(adapters: [DecodedTestAdapter(manifest: malformed)])
        }
    }
}
struct DecodedTestAdapter: NativeSourceAdapter {
    let manifest: NativeConnectorManifest
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        throw DomainValidationError.invalidState("not dispatched in manifest test")
    }
}
