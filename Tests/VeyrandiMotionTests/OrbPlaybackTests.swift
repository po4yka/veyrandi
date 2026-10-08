import Testing
@testable import VeyrandiUI

@Suite("Orb playback lifetime")
struct OrbPlaybackTests {
    @Test("Pause retains phase and resume excludes suspended time")
    func pauseResume() {
        var playback = OrbPlayback()
        playback.update(state: .working, running: true, now: 10)
        #expect(playback.elapsed(for: .working, at: 12) == 2)
        playback.update(state: .working, running: false, now: 12)
        #expect(playback.elapsed(for: .working, at: 90) == 2)
        playback.update(state: .working, running: true, now: 90)
        #expect(playback.elapsed(for: .working, at: 91) == 3)
    }

    @Test("State changes reset phase even while paused")
    func stateChanges() {
        var playback = OrbPlayback()
        playback.update(state: .working, running: true, now: 1)
        playback.update(state: .searching, running: false, now: 4)
        #expect(playback.elapsed(for: .searching, at: 10) == 0)
        playback.update(state: .solving, running: true, now: 10)
        playback.update(state: .listening, running: true, now: 11)
        #expect(playback.elapsed(for: .listening, at: 12) == 1)
    }

    @Test("A pattern that is not synchronized yet starts from its initial phase")
    func unsynchronizedState() {
        var playback = OrbPlayback()
        #expect(playback.elapsed(for: .working, at: 3) == 0)
        playback.update(state: .working, running: true, now: 1)
        #expect(playback.elapsed(for: .working, at: 13) == 12)
        #expect(playback.elapsed(for: .searching, at: 13) == 0)
        playback.update(state: .working, running: false, now: 13)
        #expect(playback.elapsed(for: .solving, at: 20) == 0)
    }

    @Test("Repeated lifecycle updates do not restart the clock")
    func repeatedUpdates() {
        var playback = OrbPlayback()
        playback.update(state: .working, running: false, now: 0)
        #expect(playback.elapsed(for: .working, at: 5) == 0)
        playback.update(state: .working, running: true, now: 5)
        playback.update(state: .working, running: true, now: 6)
        #expect(playback.elapsed(for: .working, at: 7) == 2)
        playback.update(state: .working, running: false, now: 7)
        playback.update(state: .working, running: false, now: 20)
        #expect(playback.elapsed(for: .working, at: 21) == 2)
    }

    @Test("Every eligibility gate suspends work and preserves phase", arguments: 0..<5)
    func lifecycle(gate: Int) {
        var activity = OrbActivity(mounted: true)
        var playback = OrbPlayback()
        playback.update(state: .working, running: activity.shouldAnimate, now: 0)
        switch gate {
        case 0: activity.requested = false
        case 1: activity.mounted = false
        case 2: activity.visible = false
        case 3: activity.sceneActive = false
        default: activity.reducedMotion = true
        }
        #expect(!activity.shouldAnimate)
        playback.update(state: .working, running: activity.shouldAnimate, now: 2)
        #expect(playback.elapsed(for: .working, at: 60) == 2)
        playback.update(state: .working, running: true, now: 60)
        #expect(playback.elapsed(for: .working, at: 61) == 3)
    }
}
