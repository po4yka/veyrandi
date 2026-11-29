import Foundation
import VeyrandiApplication

enum SystemSurfacePreferenceStore {
    static func read(namespace: UUID?) -> SystemSurfacePreferences {
        guard let data = UserDefaults.standard.data(forKey: key(namespace: namespace)) else { return .fresh }
        do {
            return try JSONDecoder().decode(SystemSurfacePreferences.self, from: data)
        } catch {
            NativeFailureLog.record("system surface preferences decode", error)
            return .fresh
        }
    }

    static func persist(_ value: SystemSurfacePreferences, namespace: UUID?) {
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(value), forKey: key(namespace: namespace))
        } catch {
            NativeFailureLog.record("system surface preferences encode", error)
        }
    }

    private static func key(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).system-surfaces" } ?? "native.system-surfaces"
    }
}
