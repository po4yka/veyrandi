// MemberImportVisibility needs CoreFoundation for the CGFloat literal initializers;
// the unused_import analyzer does not see member-only uses.
// swiftlint:disable:next unused_import
import CoreFoundation
import Testing
@testable import VeyrandiUI

@Suite("Status row arrangement")
struct OrbStatusLayoutTests {
    @Test("Cancel follows the status only when both fit on one line")
    func arrangement() {
        #expect(OrbStatusLayout.isHorizontal(width: 300, status: 200, cancel: 88, accessibilitySize: false))
        #expect(!OrbStatusLayout.isHorizontal(width: 299, status: 200, cancel: 88, accessibilitySize: false))
        #expect(OrbStatusLayout.isHorizontal(width: nil, status: 900, cancel: 88, accessibilitySize: false))
    }

    @Test("Accessibility text sizes always place Cancel below the status")
    func accessibilitySize() {
        #expect(!OrbStatusLayout.isHorizontal(width: 1000, status: 200, cancel: 88, accessibilitySize: true))
        #expect(!OrbStatusLayout.isHorizontal(width: nil, status: 200, cancel: 88, accessibilitySize: true))
    }
}
