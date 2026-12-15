import CoreImage
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

#if os(macOS) || (os(iOS) && !targetEnvironment(simulator))
    import Vision
#endif

struct NativeSyncRecoveryKitCodeTests {
    @Test func theQRCodeReadsBackAsTheKitText() async throws {
        let space = try #require(UUID(uuidString: "D532E656-F2B4-43FC-9A2E-F0A6156FB821"))
        try await checkReadback(SpaceID(space))
        try await checkReadback(SpaceID())
    }

    private func checkReadback(_ space: SpaceID) async throws {
        let kit = try NativeSyncRecoveryKit(spaceID: space, code: Data((0..<32).map { UInt8($0 * 7 % 251) }))
        let image = try #require(kit.qrCode)
        let detector = try #require(
            CIDetector(
                ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
        let features = detector.features(in: CIImage(cgImage: image))
        try #require(features.count == 1)
        let text = try #require((features.first as? CIQRCodeFeature)?.messageString)
        #expect(text == kit.text)
        #expect(try NativeSyncRecoveryKit(text: text) == kit)
        #if os(macOS) || (os(iOS) && !targetEnvironment(simulator))
            let codes = try await DetectBarcodesRequest().perform(on: image)
            #expect(codes.map(\.symbology) == [.qr])
            #expect(codes.compactMap(\.payloadString) == [kit.text])
        #endif
    }
}
