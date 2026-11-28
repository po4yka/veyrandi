import Synchronization

public protocol NativeDevicePreferenceStore: Sendable {
    func value<Value: Codable & Sendable>(_ type: Value.Type, forKey key: String) -> Value?
    func set<Value: Codable & Sendable>(_ value: Value?, forKey key: String)
}

public final class NativeMemoryPreferenceStore: NativeDevicePreferenceStore {
    private let values = Mutex<[String: any Sendable]>([:])

    public init() {}

    public func value<Value: Codable & Sendable>(_ type: Value.Type, forKey key: String) -> Value? {
        values.withLock { $0[key] as? Value }
    }

    public func set<Value: Codable & Sendable>(_ value: Value?, forKey key: String) {
        values.withLock { $0[key] = value }
    }
}
