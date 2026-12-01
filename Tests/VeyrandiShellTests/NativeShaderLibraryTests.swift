import SwiftUI
import Testing
import VeyrandiUI
#if os(iOS)
    import UIKit
#endif

@MainActor
struct NativeShaderLibraryTests {
    private var library: ShaderLibrary { .bundle(VeyrandiTypography.localizationBundle) }

    #if os(iOS)
        @Test func unlockFrostGrainLoadsFromTheUIBundle() throws {
            let image = try #require(
                UIImage(named: "PageFrostGrain", in: VeyrandiTypography.localizationBundle, with: nil))
            #expect(image.size.width > 0 && image.size.height > 0)
        }
    #endif

    @Test func everyEffectCompilesWithItsArguments() async throws {
        let size = CGSize(width: 100, height: 20)
        try await library.veyrandiFrost(.float(0.5)).compile(as: .layerEffect)
        try await library.veyrandiInk(.float(0.5), .float2(size)).compile(as: .colorEffect)
        try await library.veyrandiLens(.float2(CGPoint(x: 10, y: 10)), .float(18), .float(1.4))
            .compile(as: .distortionEffect)
        try await library.veyrandiSweep(.float(0.4), .float2(size), .color(.primary), .float(0.2))
            .compile(as: .colorEffect)
    }
}
