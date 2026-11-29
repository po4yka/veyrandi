import Testing
import VeyrandiApplication

struct NativeMemoryPreferenceStoreTests {
    @Test func storedValuesComeBackByKeyAndType() {
        let store = NativeMemoryPreferenceStore()
        #expect(store.value(Int.self, forKey: "count") == nil)
        store.set(3, forKey: "count")
        store.set("dark", forKey: "theme")
        #expect(store.value(Int.self, forKey: "count") == 3)
        #expect(store.value(String.self, forKey: "theme") == "dark")
    }

    @Test func aWrongTypeOrANilValueReadsAsNil() {
        let store = NativeMemoryPreferenceStore()
        store.set(3, forKey: "count")
        #expect(store.value(String.self, forKey: "count") == nil)
        store.set(Int?.none, forKey: "count")
        #expect(store.value(Int.self, forKey: "count") == nil)
    }
}
