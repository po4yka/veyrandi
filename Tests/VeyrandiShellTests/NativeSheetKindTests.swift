#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// iPad sheet kinds: a 340 pt popover, a 540 pt form sheet, and a 720 pt large form sheet (DESIGN.md §11).
    struct NativeSheetKindTests {
        @Test func eachKindHasItsIPadWidth() {
            #expect(NativeSheetKind.popover.width == 340)
            #expect(NativeSheetKind.form.width == 540)
            #expect(NativeSheetKind.largeForm.width == 720)
        }
    }
#endif
