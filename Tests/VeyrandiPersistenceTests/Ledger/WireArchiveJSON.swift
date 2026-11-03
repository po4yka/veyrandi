import Foundation

/// Encodes and decodes archive wire values as the stores do, and changes one encoded field to model a damaged archive.
enum WireArchiveJSON {
    enum Fault: Error { case missingPath }

    static func roundTrip<Wire: Codable>(_ wire: Wire) throws -> Wire {
        try JSONDecoder().decode(Wire.self, from: JSONEncoder().encode(wire))
    }

    /// The JSON object of an encoded value, to put into another encoded value.
    static func object(_ value: some Encodable) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
    }

    /// The wire value after the field at `path` gets `value`; nil writes JSON null. A number indexes an array.
    /// The last path element can name a field that the encoder left out.
    static func replacing<Wire: Codable>(_ path: [String], with value: Any?, in wire: Wire) throws -> Wire {
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(wire))
        let edited = try replace(path[...], with: value ?? NSNull(), in: encoded)
        return try JSONDecoder().decode(Wire.self, from: JSONSerialization.data(withJSONObject: edited))
    }

    private static func replace(_ path: ArraySlice<String>, with value: Any, in object: Any) throws -> Any {
        guard let key = path.first else { return value }
        if var array = object as? [Any] {
            guard let index = Int(key), array.indices.contains(index) else { throw Fault.missingPath }
            array[index] = try replace(path.dropFirst(), with: value, in: array[index])
            return array
        }
        guard var dictionary = object as? [String: Any] else { throw Fault.missingPath }
        if path.count == 1 {
            dictionary[key] = value
        } else {
            guard let child = dictionary[key] else { throw Fault.missingPath }
            dictionary[key] = try replace(path.dropFirst(), with: value, in: child)
        }
        return dictionary
    }
}
