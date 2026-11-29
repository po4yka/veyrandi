#if os(iOS)
    import Foundation
    import Testing
    @testable import VeyrandiUI

    struct LumenLoopTests {
        private let start = Date(timeIntervalSinceReferenceDate: 1000)

        @Test func aStoppedLoopKeepsItsFrame() {
            var loop = LumenLoop()
            loop.set(running: true, at: start)
            #expect(loop.time(at: start + 4) == 4)
            loop.set(running: false, at: start + 4)
            #expect(!loop.isRunning)
            #expect(loop.time(at: start + 4) == 4)
            #expect(loop.time(at: start + 60) == 4)
        }

        @Test func aLoopContinuesFromTheFrameAtWhichItStopped() {
            var loop = LumenLoop()
            loop.set(running: true, at: start)
            loop.set(running: false, at: start + 4)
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

        @Test(arguments: [true, false], [true, false])
        func theLoopRunsOnlyOnAVisibleUncoveredPage(covered: Bool, onScreen: Bool) {
            let runs = LumenLoop.runs(
                onScreen: onScreen, sceneActive: true, covered: covered, reduceMotion: false, lowPower: false)
            #expect(runs == (onScreen && !covered))
        }

        @Test(arguments: [[false, false, false], [true, true, false], [true, false, true]])
        func theLoopStopsForTheSceneAndTheSystemSettings(state: [Bool]) {
            let runs = LumenLoop.runs(
                onScreen: true, sceneActive: state[0], covered: false, reduceMotion: state[1], lowPower: state[2])
            #expect(!runs)
        }

        @Test(arguments: 0..<32)
        func aHeroLoopRunsOnlyWithNoStopCondition(mask: Int) {
            let flags = (0..<5).map { mask & (1 << $0) != 0 }
            let runs = LumenLoop.runs(
                onScreen: flags[0], sceneActive: flags[1], reduceMotion: flags[2], lowPower: flags[3], hot: flags[4])
            #expect(runs == (flags[0] && flags[1] && !flags[2] && !flags[3] && !flags[4]))
        }

        @Test func onlyASeriousOrCriticalThermalStateIsHot() {
            #expect(!LumenLoop.isHot(.nominal))
            #expect(!LumenLoop.isHot(.fair))
            #expect(LumenLoop.isHot(.serious))
            #expect(LumenLoop.isHot(.critical))
        }
    }
#endif
