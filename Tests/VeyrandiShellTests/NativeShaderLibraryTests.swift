import SwiftUI
import Testing
import VeyrandiUI
#if os(iOS)
    import ImageIO
#endif

@MainActor
struct NativeShaderLibraryTests {
    private var library: ShaderLibrary { .bundle(VeyrandiTypography.localizationBundle) }

    #if os(iOS)
        @Test func unlockFrostGrainLoadsFromTheUIBundle() throws {
            let url = try #require(
                VeyrandiTypography.localizationBundle.url(forResource: "PageFrostGrain", withExtension: "png"))
            let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
            let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            #expect([.first, .last, .premultipliedFirst, .premultipliedLast].contains(image.alphaInfo))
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
