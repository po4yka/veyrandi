import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI
import Vision

struct NativeSyncRecoveryKitCodeTests {
    @Test func theQRCodeReadsBackAsTheKitText() async throws {
        let kit = try NativeSyncRecoveryKit(spaceID: SpaceID(), code: Data((0..<32).map { UInt8($0 * 7 % 251) }))
        let image = try #require(kit.qrCode)
        let codes = try await DetectBarcodesRequest().perform(on: image)
        #expect(codes.compactMap(\.payloadString) == [kit.text])
        #expect(try NativeSyncRecoveryKit(text: kit.text) == kit)
    }
}
