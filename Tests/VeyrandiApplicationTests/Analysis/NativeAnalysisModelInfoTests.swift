import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Analysis model routes")
struct NativeAnalysisModelInfoTests {
    @Test("The on-device model runs locally and sends the request to no service")
    func onDeviceModelIsLocal() {
        let model = NativeAnalysisModelInfo(contextSize: 4096, runtime: "Synthetic runtime")
        #expect(model.modelID == NativeAnalysisModelInfo.onDeviceModelID)
        #expect(model.route == .local)
        #expect(model.serviceID == NativeAnalysisModelInfo.onDeviceServiceID)
        #expect(model.recipients.isEmpty)
    }

    @Test("A reviewed route is the same only for the same model, provider, and key")
    func sameRouteNeedsTheSameModel() {
        let model = NativeAnalysisModelInfo(contextSize: 4096, runtime: "Synthetic runtime")
        let larger = NativeAnalysisModelInfo(contextSize: 8192, runtime: "Other runtime")
        let other = NativeAnalysisModelInfo(modelID: "synthetic.other", contextSize: 4096, runtime: "Synthetic runtime")
        #expect(model.sameRoute(as: larger))
        #expect(!model.sameRoute(as: other))
    }
}
