import Foundation
import VeyrandiApplication

struct NativeWhatsNewStore {
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, namespace: UUID? = nil) {
        self.defaults = defaults
        key = "native.whatsNew.lastSeenVersion" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    var lastSeenVersion: String? { defaults.string(forKey: key) }

    func record(_ version: String) { defaults.set(version, forKey: key) }
}

extension NativeReleaseNotes {
    static var currentVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}
