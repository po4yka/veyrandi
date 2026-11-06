import Testing

@testable import VeyrandiUI

@Suite("About and haptics")
struct NativeAboutAndHapticsTests {
    @Test(
        "Each shipped license opens its own unchanged text",
        arguments: [
            (NativeOpenSourceLicense.geist, "SIL OPEN FONT LICENSE"), (.lucide, "ISC License"),
            (.thinkingOrbs, "Jakub Antalik"),
        ])
    func licenses(license: NativeOpenSourceLicense, phrase: String) throws {
        #expect(try #require(license.text).contains(phrase))
    }

    @Test("A result plays once, when it becomes true")
    func resultHaptic() {
        #expect(NativeHapticPolicy.resultPlays(from: false, to: true))
        #expect(!NativeHapticPolicy.resultPlays(from: true, to: true))
        #expect(!NativeHapticPolicy.resultPlays(from: true, to: false))
    }

    @Test("A scrub plays for each new value and not at its end")
    func scrubHaptic() {
        #expect(NativeHapticPolicy.selectionPlays(from: nil, to: 1))
        #expect(NativeHapticPolicy.selectionPlays(from: 1, to: 2))
        #expect(!NativeHapticPolicy.selectionPlays(from: 2, to: 2))
        #expect(!NativeHapticPolicy.selectionPlays(from: 2, to: Int?.none))
    }
}
