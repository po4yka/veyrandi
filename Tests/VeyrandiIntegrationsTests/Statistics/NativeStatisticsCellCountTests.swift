import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

struct NativeStatisticsCellCountTests {
    @Test func theCellCountIsTheProductOfTheSizes() {
        #expect(NativeStatisticsOffices.cells([1, 9, 1, 1]) == 9)
        #expect(NativeStatisticsOffices.cells([]) == 1)
    }

    /// The sizes come from the response. A plain product of these values stops the app.
    @Test func sizesThatOverflowOrAreBelowOneHaveNoCellCount() {
        #expect(NativeStatisticsOffices.cells([4_294_967_296, 4_294_967_296]) == nil)
        #expect(NativeStatisticsOffices.cells([-3, -3]) == nil)
        #expect(NativeStatisticsOffices.cells([0, 9]) == nil)
    }

    @Test func aGeostatTableWithSizesThatOverflowIsAnInvalidResponse() {
        let body =
            #"{"dataset":{"dimension":{"id":["Year","Area"],"size":[4294967296,4294967296],"Year":{"category":"#
            + #"{"index":{"2024":0},"label":{"2024":"2024"}}}},"value":[485.5]}}"#
        #expect(throws: (any Error).self) {
            try NativeStatisticsOffices.geostat(Data(body.utf8), at: Date(timeIntervalSince1970: 1_794_744_000))
        }
    }
}
