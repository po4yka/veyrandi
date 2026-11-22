import Foundation
import VeyrandiApplication

/// The private file of the action catalog. Only the app process reads it. The host app is the one writer, and the
/// file is unreadable while the device is locked.
enum NativeAutomationCatalogStore {
    private static var url: URL? {
        try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        .appendingPathComponent("Automation", isDirectory: true)
        .appendingPathComponent("catalog.json", isDirectory: false)
    }

    static func read() -> NativeAutomationCatalog? {
        guard !NativeLockComposition.storedAuthenticationEnabled(namespace: nil),
            let url, let data = try? Data(contentsOf: url)
        else { return nil }
        return try? NativeAutomationCatalog.decode(data)
    }

    /// Writes the catalog, or removes the file when there is none, such as while the app lock is on.
    static func write(_ catalog: NativeAutomationCatalog?) {
        guard let url else { return }
        guard let catalog, let data = try? NativeAutomationCatalog.encode(catalog) else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtection])
        } catch {
            // An older file can hold amounts that the current state hides, so no catalog is the safe result.
            try? FileManager.default.removeItem(at: url)
        }
    }
}
