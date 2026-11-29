import Foundation
public import VeyrandiApplication

public struct UserDefaultsPreferenceStore: NativeDevicePreferenceStore {
    private let suiteName: String?

    public init(suiteName: String? = nil) { self.suiteName = suiteName }

    private var defaults: UserDefaults { suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard }

    public func value<Value: Codable & Sendable>(_ type: Value.Type, forKey key: String) -> Value? {
        let defaults = defaults
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            defaults.removeObject(forKey: key)
            return nil
        }
    }

    public func set<Value: Codable & Sendable>(_ value: Value?, forKey key: String) {
        let defaults = defaults
        guard let value else { defaults.removeObject(forKey: key); return }
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            defaults.removeObject(forKey: key)
        }
    }
}
