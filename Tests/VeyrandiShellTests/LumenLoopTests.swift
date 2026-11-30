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

        @Test(arguments: 0..<64)
        func aHeroLoopRunsOnlyWithNoStopCondition(mask: Int) {
            let flags = (0..<6).map { mask & (1 << $0) != 0 }
            let hero = LumenLoop.Hero(
                onScreen: flags[0], sceneActive: flags[1], covered: flags[2], reduceMotion: flags[3],
                lowPower: flags[4], hot: flags[5])
            #expect(hero.runs == (flags[0] && flags[1] && !flags[2] && !flags[3] && !flags[4] && !flags[5]))
        }

        @Test func onlyASeriousOrCriticalThermalStateIsHot() {
            #expect(!LumenLoop.isHot(.nominal))
            #expect(!LumenLoop.isHot(.fair))
            #expect(LumenLoop.isHot(.serious))
            #expect(LumenLoop.isHot(.critical))
        }

        @Test @MainActor func aTouchGivesOneRingAndAStopClearsTheTilt() {
            let responses = LumenOpticsResponses(motion: nil)
            #expect(responses.moment(at: .now).touch.w == 0)
            responses.touched(at: SIMD2(120, 340))
            let ring = responses.moment(at: .now + 0.5).touch
            #expect(ring.x == 120 && ring.y == 340 && ring.w == 1)
            #expect(responses.moment(at: .now + LumenOpticsResponses.ring + 1).touch.w == 0)
            responses.hold(SIMD2(0.2, -0.1))
            #expect(responses.moment(at: .now).tilt == SIMD2(0.2, -0.1))
            responses.stop()
            #expect(responses.moment(at: .now).tilt == .zero)
        }

        @Test @MainActor func aPageStopsOnlyItsOwnPlaceInTheSharedReader() {
            let reader = LumenLoopTestReader()
            let first = LumenOpticsResponses(motion: reader)
            let second = LumenOpticsResponses(motion: reader)
            first.start()
            second.start()
            #expect(reader.samples.count == 2)
            first.stop()
            first.stop()
            #expect(Array(reader.samples.keys) == [ObjectIdentifier(second)])
            second.stop()
            #expect(reader.samples.isEmpty)
        }
    }

    @MainActor
    private final class LumenLoopTestReader: LumenOpticsMotion {
        var samples: [ObjectIdentifier: @MainActor (SIMD3<Double>, TimeInterval) -> Void] = [:]

        func start(_ owner: ObjectIdentifier, sample: @escaping @MainActor (SIMD3<Double>, TimeInterval) -> Void) {
            samples[owner] = sample
        }

        func stop(_ owner: ObjectIdentifier) {
            samples[owner] = nil
        }
    }
#endif
