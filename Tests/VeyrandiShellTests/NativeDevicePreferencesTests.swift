import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiPersistence

@testable import VeyrandiUI

@MainActor
struct NativeDevicePreferencesTests {
    private struct Delivery: Codable, Equatable, Sendable {
        let fileName: String
    }

    @Test("The observable preferences read and write through the store")
    func observablePreferences() {
        let store = NativeMemoryPreferenceStore()
        let preferences = NativeDevicePreferences(store: store)
        #expect(preferences.value(Bool.self, forKey: "seen") == nil)
        preferences.set(true, forKey: "seen")
        #expect(preferences.value(Bool.self, forKey: "seen") == true)
        #expect(store.value(Bool.self, forKey: "seen") == true)
        preferences.set(Bool?.none, forKey: "seen")
        #expect(preferences.value(Bool.self, forKey: "seen") == nil)
    }

    @Test("The UserDefaults store keeps a value, removes a nil value, and drops data that does not decode")
    func userDefaultsStore() throws {
        let suite = "device-preferences-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsPreferenceStore(suiteName: suite)
        store.set(Delivery(fileName: "2026-09.csv"), forKey: "last")
        #expect(store.value(Delivery.self, forKey: "last") == Delivery(fileName: "2026-09.csv"))
        store.set(Delivery?.none, forKey: "last")
        #expect(defaults.object(forKey: "last") == nil)
        defaults.set(Data("not json".utf8), forKey: "broken")
        #expect(store.value(Delivery.self, forKey: "broken") == nil)
        #expect(defaults.object(forKey: "broken") == nil)
    }

    @Test("A preview fixture builds its content from a value or from the error text")
    func previewFixture() {
        _ = NativePreviewFixture({ 3 }, content: { Text(verbatim: "\($0)") }).body
        _ =
            NativePreviewFixture(
                { () throws -> Int in throw CocoaError(.fileNoSuchFile) }, content: { Text(verbatim: "\($0)") }
            )
            .body
    }
}
