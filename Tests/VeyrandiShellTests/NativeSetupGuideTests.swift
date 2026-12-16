#if os(iOS)
    import Testing

    @testable import VeyrandiUI

    struct NativeSetupGuideTests {
        @Test(
            "Shared spaces shows only with the sync row and the sharing row", arguments: [false, true], [false, true])
        func sharedSpacesNeedsBothRows(sync: Bool, sharing: Bool) {
            let guides = NativeSetupGuide.available(sync: sync, sharing: sharing)
            #expect(guides.contains(.sharing) == (sync && sharing))
            #expect(guides.filter { $0 != .sharing } == [.widgets, .shortcuts, .wallet, .messages])
        }
    }
#endif
