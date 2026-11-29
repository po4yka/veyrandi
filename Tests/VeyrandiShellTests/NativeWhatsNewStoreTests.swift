import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiUI

struct NativeWhatsNewStoreTests {
    @Test func storeKeepsNamespacesApart() throws {
        let store = NativeMemoryPreferenceStore()
        let one = NativeWhatsNewStore(store: store, namespace: UUID())
        let none = NativeWhatsNewStore(store: store)
        #expect(one.lastSeenVersion == nil)
        one.record("0.1.0")
        #expect(one.lastSeenVersion == "0.1.0")
        #expect(none.lastSeenVersion == nil)
    }
}
