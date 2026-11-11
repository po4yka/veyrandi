import Foundation
import Testing
import VeyrandiApplication

@Suite("A save that fails for lack of storage")
struct NativeStorageFullTests {
    @Test("Out-of-space errors of files and SQLite are found, also when wrapped")
    func found() {
        #expect(NativeStorageFull.matches(CocoaError(.fileWriteOutOfSpace)))
        #expect(NativeStorageFull.matches(POSIXError(.ENOSPC)))
        #expect(NativeStorageFull.matches(NSError(domain: "NSSQLiteErrorDomain", code: 13)))
        let wrapped = NSError(
            domain: NSCocoaErrorDomain, code: 134030,
            userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))])
        #expect(NativeStorageFull.matches(wrapped))
        let detailed = NSError(
            domain: NSCocoaErrorDomain, code: 1560,
            userInfo: ["NSDetailedErrors": [NSError(domain: "NSSQLiteErrorDomain", code: 13)]])
        #expect(NativeStorageFull.matches(detailed))
    }

    @Test("Other failures are not a full storage")
    func other() {
        #expect(!NativeStorageFull.matches(CocoaError(.fileWriteNoPermission)))
        #expect(!NativeStorageFull.matches(NSError(domain: "NSSQLiteErrorDomain", code: 5)))
        #expect(!NativeStorageFull.matches(CancellationError()))
    }
}
