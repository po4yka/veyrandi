import Foundation
import SwiftData

@Model
final class StoredNativeLocalRegistry {
    @Attribute(.unique) var key: String
    var contents: Data
    init(contents: Data) { key = "registry"; self.contents = contents }
}

@Model
final class StoredNativeRestoreStaging {
    @Attribute(.unique) var operationKey: String
    var binding: Data
    init(operationID: UUID, binding: Data) { operationKey = operationID.uuidString; self.binding = binding }
}

enum NativeLocalRegistryDisk {
    static func contents(root: URL) throws -> NativeLocalRegistryContents {
        let url = root.appending(path: "local-registry.sqlite")
        guard FileManager.default.fileExists(atPath: url.path) else { throw LedgerPersistenceError.invalidArchive }
        let schema = Schema([StoredNativeLocalRegistry.self, StoredNativeRestoreStaging.self])
        let config = ModelConfiguration(
            "NativeLocalRegistry", schema: schema, url: url, allowsSave: false, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: schema, configurations: [config]))
        let rows = try context.fetch(FetchDescriptor<StoredNativeLocalRegistry>())
        guard rows.count == 1, let row = rows.first, row.key == "registry" else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try JSONDecoder().decode(NativeLocalRegistryWire.self, from: row.contents).value()
    }
}
