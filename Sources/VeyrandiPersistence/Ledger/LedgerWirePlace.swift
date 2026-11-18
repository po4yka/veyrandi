import Foundation
import VeyrandiCore

struct LedgerWirePlace: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let latitude: Double?
    let longitude: Double?
    let accuracyMeters: Double?
    let address: String?

    init(_ value: Place) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
        latitude = value.location?.latitude; longitude = value.location?.longitude
        accuracyMeters = value.location?.accuracyMeters; address = value.address
    }

    func value() throws -> Place {
        let location: GeoLocation?
        switch (latitude, longitude) {
        case (let latitude?, let longitude?):
            location = try .init(latitude: latitude, longitude: longitude, accuracyMeters: accuracyMeters)
        case (nil, nil) where accuracyMeters == nil: location = nil
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(id: .init(id), metadata: metadata.value(), name: name, location: location, address: address)
    }
}
