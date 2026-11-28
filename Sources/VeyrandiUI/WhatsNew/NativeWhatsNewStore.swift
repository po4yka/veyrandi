import Foundation
import VeyrandiApplication

struct NativeWhatsNewStore {
    private let store: any NativeDevicePreferenceStore
    private let key: String

    init(store: any NativeDevicePreferenceStore, namespace: UUID? = nil) {
        self.store = store
        key = "native.whatsNew.lastSeenVersion" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    var lastSeenVersion: String? { store.value(String.self, forKey: key) }

    func record(_ version: String) { store.set(version, forKey: key) }
}

extension NativeReleaseNotes {
    static var currentVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}
