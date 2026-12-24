import SwiftUI
import Testing

@testable import VeyrandiUI

@Suite("Privacy cover policy")
struct PrivacyCoverPolicyTests {
    @Test(
        "The cover shows only when the scene is not active and amounts are hidden",
        arguments: [
            (ScenePhase.active, false, false),
            (.active, true, false),
            (.inactive, false, false),
            (.inactive, true, true),
            (.background, false, false),
            (.background, true, true),
        ]
    )
    func isCovered(phase: ScenePhase, amountsHidden: Bool, expected: Bool) {
        #expect(PrivacyCoverPolicy.isCovered(phase: phase, amountsHidden: amountsHidden) == expected)
    }

    @Test(
        "Hide in the app switcher covers each scene that is not active",
        arguments: [(ScenePhase.active, false), (.inactive, true), (.background, true)]
    )
    func appSwitcher(phase: ScenePhase, expected: Bool) {
        #expect(
            PrivacyCoverPolicy.isCovered(phase: phase, amountsHidden: false, hidesInAppSwitcher: true) == expected)
    }

    @Test("A scene that connects has no cover only until the book is open", arguments: [true, false])
    func connecting(isBookOpen: Bool) {
        for (amountsHidden, hidesInAppSwitcher) in [(true, false), (false, true), (true, true)] {
            #expect(
                PrivacyCoverPolicy.isCovered(
                    phase: .inactive, amountsHidden: amountsHidden, hidesInAppSwitcher: hidesInAppSwitcher,
                    isConnecting: true, isBookOpen: isBookOpen) == isBookOpen)
        }
    }

    @Test("A scene that was active keeps its cover also when no book is open")
    func closedBook() {
        #expect(PrivacyCoverPolicy.isCovered(phase: .inactive, amountsHidden: true, isBookOpen: false))
    }

    @Test(
        "The cover fades out in 0.2 seconds, and Reduce Motion removes it at once",
        arguments: [(false, 0.2), (true, 0.0)]
    )
    func removalDuration(reduceMotion: Bool, expected: Double) {
        #expect(PrivacyCoverPolicy.removalDuration(reduceMotion: reduceMotion) == expected)
    }
}
