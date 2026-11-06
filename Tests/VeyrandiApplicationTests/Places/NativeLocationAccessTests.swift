import Testing
import VeyrandiApplication

struct NativeLocationAccessTests {
    @Test func deniedAccessSaysSoAndShowsNoPosition() {
        #expect(NativeLocationAccess.denied.showsOffNote)
        #expect(!NativeLocationAccess.denied.showsPosition)
    }

    @Test func accessNotAskedIsNotAnErrorAndShowsNoPosition() {
        #expect(!NativeLocationAccess.notAsked.showsOffNote)
        #expect(!NativeLocationAccess.notAsked.showsPosition)
    }

    @Test func allowedAccessShowsThePosition() {
        #expect(!NativeLocationAccess.allowed.showsOffNote)
        #expect(NativeLocationAccess.allowed.showsPosition)
    }
}
