import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeGeoLocationValidityTests {
    @Test func validCoordinatesKeepTheirValues() throws {
        let location = try #require(GeoLocation.ifValid(latitude: 52.5, longitude: 13.4))
        #expect(location.latitude == 52.5)
        #expect(location.longitude == 13.4)
    }

    @Test(arguments: [(91.0, 0.0), (-91.0, 0.0), (0.0, 181.0), (0.0, -181.0), (Double.nan, 0.0)])
    func outOfRangeCoordinatesGiveNil(latitude: Double, longitude: Double) {
        #expect(GeoLocation.ifValid(latitude: latitude, longitude: longitude) == nil)
    }
}
