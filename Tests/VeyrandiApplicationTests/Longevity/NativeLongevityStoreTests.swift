import Foundation
import Testing
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiPersistence

@Suite("Native longevity profile storage")
struct NativeLongevityStoreTests {
    @Test func theProfileFolderStaysOutOfBackupAfterEachSave() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appending(path: "Longevity").appending(path: UUID().uuidString)
        let store = NativeLongevityStore(
            url: folder.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
            decode: NativeEurostatMortality.release)
        try store.save(NativeLongevityRecord(), replacing: store.load())
        try store.save(NativeLongevityRecord(), replacing: store.load())
        var reread = folder
        reread.removeAllCachedResourceValues()
        #expect(try reread.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    #if os(iOS)
        @Test func theProfileFileHasCompleteProtectionAfterEachSave() throws {
            let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = NativeLongevityStore(
                url: root.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
                decode: NativeEurostatMortality.release)
            try store.save(NativeLongevityRecord(), replacing: store.load())
            try store.save(NativeLongevityRecord(), replacing: store.load())
            var file = store.url
            file.removeAllCachedResourceValues()
            let protection = try #require(file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection)
            #if targetEnvironment(simulator)
                #expect(protection == .complete || protection == .completeUntilFirstUserAuthentication)
            #else
                #expect(protection == .complete)
            #endif
        }
    #endif
}
