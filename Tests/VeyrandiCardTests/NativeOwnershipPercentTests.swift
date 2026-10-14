import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiUI

struct NativeOwnershipPercentTests {
    @Test(arguments: [("en_US", "."), ("ru_RU", ",")])
    func tinyOwnershipKeepsTheExactPercentInsteadOfShowingZero(locale: String, separator: String) throws {
        let local = Localizer(locale: .init(identifier: locale))
        let fraction = try ExactDecimal("0." + String(repeating: "0", count: 39) + "1")
        let expected = "0" + separator + String(repeating: "0", count: 37) + "1"
        #expect(local.ownershipPercent(fraction).contains(expected))
    }
    @Test func smallestCoreOwnershipKeepsItsLastPercentDigit() throws {
        let local = Localizer(locale: .init(identifier: "en_US"))
        let ratio = try ExactDecimal("0." + String(repeating: "0", count: 127) + "1")
        let expected = "0." + String(repeating: "0", count: 125) + "1%"
        #expect(local.ownershipPercent(ratio) == expected)
    }
    @Test func wholeZeroAndRussianSpaceAreExplicit() throws {
        let english = Localizer(locale: .init(identifier: "en_US"))
        #expect(english.ownershipPercent(.zero) == "0%")
        #expect(english.ownershipPercent(.one) == "100%")
        #expect(english.ownershipPercent(try .init("0.5")) == "50%")
        let russian = Localizer(locale: .init(identifier: "ru_RU"))
        #expect(russian.ownershipPercent(try .init("0.5")) == "50\u{202F}%")
    }
}
