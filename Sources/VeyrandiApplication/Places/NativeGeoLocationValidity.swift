public import VeyrandiCore

extension GeoLocation {
    public static func ifValid(latitude: Double, longitude: Double) -> GeoLocation? {
        do { return try GeoLocation(latitude: latitude, longitude: longitude) } catch { return nil }
    }
}
