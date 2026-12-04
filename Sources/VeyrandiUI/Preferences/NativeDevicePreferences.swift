public import Observation
public import SwiftUI
public import VeyrandiApplication

@MainActor @Observable
public final class NativeDevicePreferences {
    @ObservationIgnored public let store: any NativeDevicePreferenceStore
    private var revision = 0

    nonisolated public init(store: any NativeDevicePreferenceStore) { self.store = store }

    nonisolated static let detached = NativeDevicePreferences(store: NativeMemoryPreferenceStore())

    public func value<Value: Codable & Sendable>(_ type: Value.Type, forKey key: String) -> Value? {
        _ = revision
        return store.value(type, forKey: key)
    }

    public func set<Value: Codable & Sendable>(_ value: Value?, forKey key: String) {
        store.set(value, forKey: key)
        revision += 1
    }

    var tiltAndTouchEffects: Bool {
        get { value(Bool.self, forKey: "native.tiltAndTouchEffects") ?? true }
        set { set(newValue, forKey: "native.tiltAndTouchEffects") }
    }

    var includesImportedHistory: Bool {
        get { value(Bool.self, forKey: "native.analytics.includesImportedHistory") ?? true }
        set { set(newValue, forKey: "native.analytics.includesImportedHistory") }
    }
}

extension EnvironmentValues {
    @Entry public var nativeDevicePreferences = NativeDevicePreferences.detached
}
