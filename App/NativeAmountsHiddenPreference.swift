import Foundation

enum NativeAmountsHiddenPreference {
    static func stored(namespace: UUID?) -> Bool {
        UserDefaults.standard.bool(forKey: key(namespace: namespace))
    }

    static func persist(_ hidden: Bool, namespace: UUID?) {
        UserDefaults.standard.set(hidden, forKey: key(namespace: namespace))
    }

    private static func key(namespace: UUID?) -> String {
        "dev.po4yka.veyrandi.privacy.amountsHidden" + (namespace.map { ".\($0.uuidString)" } ?? "")
    }
}
