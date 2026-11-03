import Foundation
import Testing

@testable import VeyrandiUI

struct NativeWhatsNewStoreTests {
    @Test func storeKeepsNamespacesApart() throws {
        let suite = "whatsnew-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let one = NativeWhatsNewStore(defaults: defaults, namespace: UUID())
        let none = NativeWhatsNewStore(defaults: defaults)
        #expect(one.lastSeenVersion == nil)
        one.record("0.1.0")
        #expect(one.lastSeenVersion == "0.1.0")
        #expect(none.lastSeenVersion == nil)
    }
}
