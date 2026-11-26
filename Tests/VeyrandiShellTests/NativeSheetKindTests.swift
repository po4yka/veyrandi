#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    struct NativeSheetKindTests {
        @Test func eachKindHasItsIPadWidth() {
            #expect(NativeSheetKind.popover.width == 340)
            #expect(NativeSheetKind.form.width == 540)
            #expect(NativeSheetKind.largeForm.width == 720)
        }
    }
#endif
