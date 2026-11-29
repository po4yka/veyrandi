import Foundation
import VeyrandiApplication

enum NativeAutomationCatalogStore {
    private static var url: URL? {
        do {
            return try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
            )
            .appendingPathComponent("Automation", isDirectory: true)
            .appendingPathComponent("catalog.json", isDirectory: false)
        } catch {
            NativeFailureLog.record("automation catalog location", error)
            return nil
        }
    }

    static func read() -> NativeAutomationCatalog? {
        guard !NativeLockComposition.storedAuthenticationEnabled(namespace: nil), let url else { return nil }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where isAbsent(error) {
            return nil
        } catch {
            NativeFailureLog.record("automation catalog read", error)
            return nil
        }
        do {
            return try NativeAutomationCatalog.decode(data)
        } catch {
            NativeFailureLog.record("automation catalog decode", error)
            return nil
        }
    }

    static func write(_ catalog: NativeAutomationCatalog?) {
        guard let url else { return }
        guard let catalog else {
            remove(url)
            return
        }
        do {
            let data = try NativeAutomationCatalog.encode(catalog)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
        } catch {
            NativeFailureLog.record("automation catalog write", error)
            remove(url)
        }
    }

    private static func isAbsent(_ error: CocoaError) -> Bool {
        error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile
    }

    private static func remove(_ url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where isAbsent(error) {
            return
        } catch {
            NativeFailureLog.record("automation catalog remove", error)
        }
    }
}
