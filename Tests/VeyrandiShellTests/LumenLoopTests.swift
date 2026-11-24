#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    /// The state of the aurora loop of a page (DESIGN.md section 10, Light in a transition).
    struct LumenLoopTests {
        private let start = Date(timeIntervalSinceReferenceDate: 1000)

        @Test func aStoppedLoopKeepsItsFrame() {
            var loop = LumenLoop()
            loop.set(running: true, at: start)
            #expect(loop.time(at: start + 4) == 4)
            // A sheet opens above the page.
            loop.set(running: false, at: start + 4)
            #expect(!loop.isRunning)
            #expect(loop.time(at: start + 4) == 4)
            #expect(loop.time(at: start + 60) == 4)
        }

        @Test func aLoopContinuesFromTheFrameAtWhichItStopped() {
            var loop = LumenLoop()
            loop.set(running: true, at: start)
            loop.set(running: false, at: start + 4)
            // The sheet closes one minute later: the first frame is the frame at which the loop stopped.
            loop.set(running: true, at: start + 64)
            #expect(loop.time(at: start + 64) == 4)
            #expect(loop.time(at: start + 66) == 6)
        }

        @Test func aRepeatedStateDoesNotMoveTheTime() {
            var loop = LumenLoop()
            loop.set(running: true, at: start)
            loop.set(running: true, at: start + 3)
            #expect(loop.time(at: start + 5) == 5)
            loop.set(running: false, at: start + 5)
            loop.set(running: false, at: start + 9)
            #expect(loop.time(at: start + 20) == 5)
        }

        @Test func aNewLoopIsStoppedAtItsFirstFrame() {
            let loop = LumenLoop()
            #expect(!loop.isRunning)
            #expect(loop.time(at: start) == 0)
        }

        /// A pushed page and a root have the same conditions; a sheet above the page stops the loop.
        @Test(arguments: [true, false], [true, false])
        func theLoopRunsOnlyOnAVisibleUncoveredPage(covered: Bool, onScreen: Bool) {
            let runs = LumenLoop.runs(
                onScreen: onScreen, sceneActive: true, covered: covered, reduceMotion: false, lowPower: false)
            #expect(runs == (onScreen && !covered))
        }

        /// The scene, Reduce Motion, and Low Power Mode each stop the loop.
        @Test(arguments: [[false, false, false], [true, true, false], [true, false, true]])
        func theLoopStopsForTheSceneAndTheSystemSettings(state: [Bool]) {
            let runs = LumenLoop.runs(
                onScreen: true, sceneActive: state[0], covered: false, reduceMotion: state[1], lowPower: state[2])
            #expect(!runs)
        }
    }
#endif
