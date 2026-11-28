import Testing
import VeyrandiApplication

struct NativeCaptureCropAreaTests {
    @Test func fittingAreaIsKeptAndTheFullAreaIsTheFullCrop() throws {
        let crop = try #require(NativeCaptureCrop(area: 0.25, top: 0.5, width: 0.5, height: 0.25))
        #expect(crop == (try NativeCaptureCrop(left: 0.25, top: 0.5, width: 0.5, height: 0.25)))
        #expect(NativeCaptureCrop(area: 0, top: 0, width: 1, height: 1) == .full)
    }

    @Test(arguments: [
        (-0.1, 0.0, 0.5, 0.5), (0.0, -0.1, 0.5, 0.5), (0.0, 0.0, 0.05, 0.5), (0.0, 0.0, 0.5, 0.05),
        (0.6, 0.0, 0.5, 0.5), (0.0, 0.6, 0.5, 0.5),
    ])
    func areaOutsideTheImageGivesNil(left: Double, top: Double, width: Double, height: Double) {
        #expect(NativeCaptureCrop(area: left, top: top, width: width, height: height) == nil)
    }
}
