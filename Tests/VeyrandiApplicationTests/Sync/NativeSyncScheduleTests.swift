import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("When sync runs without a tap")
struct NativeSyncScheduleTests {
    @Test func leavingLowPowerModeRestartsOnlyAnActiveEnabledSchedule() {
        typealias Schedule = NativeSyncSchedule.Foreground
        #expect(Schedule(active: true, enabled: true, lowPower: true) == .once)
        #expect(Schedule(active: true, enabled: true, lowPower: false) == .polling)
        for lowPower in [true, false] {
            #expect(Schedule(active: false, enabled: true, lowPower: lowPower) == .inactive)
            #expect(Schedule(active: true, enabled: false, lowPower: lowPower) == .inactive)
        }
    }

    @Test("The app polls every two minutes while it is active, and not in Low Power Mode")
    func foregroundPoll() {
        #expect(NativeSyncSchedule.pollInterval(lowPower: false) == .seconds(120))
        #expect(NativeSyncSchedule.pollInterval(lowPower: true) == nil)
    }

    @Test("A background run syncs every book that has sync on, and none in Low Power Mode")
    func backgroundBooks() {
        let first = SpaceID(), second = SpaceID(), third = SpaceID()
        #expect(
            NativeSyncSchedule.backgroundBooks([first, second, third], syncing: [first, third], lowPower: false)
                == [first, third])
        #expect(NativeSyncSchedule.backgroundBooks([first], syncing: [first], lowPower: true).isEmpty)
    }

    @Test("The next background refresh asks for at least fifteen minutes")
    func nextRefresh() {
        let now = Date(timeIntervalSince1970: 1000)
        #expect(NativeSyncSchedule.nextBackgroundRefresh(after: now) == now.addingTimeInterval(15 * 60))
    }
    @Test func aFailedRunReportsNewDataOnlyIfABookChanged() {
        #expect(NativeSyncSchedule.backgroundOutcome(changed: true, failed: false) == .newData)
        #expect(NativeSyncSchedule.backgroundOutcome(changed: true, failed: true) == .newData)
        #expect(NativeSyncSchedule.backgroundOutcome(changed: false, failed: true) == .failed)
        #expect(NativeSyncSchedule.backgroundOutcome(changed: false, failed: false) == .noData)
    }
}
