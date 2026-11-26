import Foundation
import VeyrandiApplication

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
            try? FileManager.default.removeItem(at: url)
        }
    }
}
