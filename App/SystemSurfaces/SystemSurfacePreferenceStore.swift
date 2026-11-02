import Foundation
import VeyrandiApplication

/// Stores the system surface choices as JSON in the standard defaults, like the app-lock preference.
enum SystemSurfacePreferenceStore {
    static func read(namespace: UUID?) -> SystemSurfacePreferences {
        guard let data = UserDefaults.standard.data(forKey: key(namespace: namespace)),
            let value = try? JSONDecoder().decode(SystemSurfacePreferences.self, from: data)
        else { return .fresh }
        return value
    }

    static func persist(_ value: SystemSurfacePreferences, namespace: UUID?) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key(namespace: namespace))
    }

    private static func key(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).system-surfaces" } ?? "native.system-surfaces"
    }
}
