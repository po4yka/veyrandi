import Foundation
import Testing

@testable import VeyrandiApplication
@testable import VeyrandiUI

@MainActor
struct NativeLifeActivityBridgeTests {
    @Test func theAppLockHidesAStartedActivityAndUnlockShowsItAgain() {
        let target = SystemSurfaceLifeActivityTarget(kind: .shopping, id: UUID())
        let bridge = NativeLifeActivityBridge()
        bridge.start(target)
        #expect(bridge.shows(target))
        bridge.locked = true
        #expect(!bridge.shows(target))
        bridge.locked = false
        #expect(bridge.shows(target))
    }
}
