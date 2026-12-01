#if os(iOS)
    import Foundation
    import Testing
    import UIKit
    import VeyrandiApplication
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

        @Test(arguments: 0..<64)
        func aLoopRunsOnlyWithNoStopCondition(mask: Int) {
            let flags = (0..<6).map { mask & (1 << $0) != 0 }
            let loop = LumenLoop.Conditions(
                onScreen: flags[0], sceneActive: flags[1], covered: flags[2], reduceMotion: flags[3],
                lowPower: flags[4], hot: flags[5])
            #expect(loop.runs == (flags[0] && flags[1] && !flags[2] && !flags[3] && !flags[4] && !flags[5]))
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

        @Test @MainActor func theSwitchStopsTheReaderAndTheRing() {
            let reader = LumenLoopTestReader()
            let responses = LumenOpticsResponses(motion: reader)
            responses.start()
            #expect(reader.samples.count == 1)
            responses.isOn = false
            responses.start()
            #expect(reader.samples.isEmpty)
            responses.touched(at: SIMD2(120, 340))
            #expect(responses.moment(at: .now).touch.w == 0)
            responses.isOn = true
            responses.start()
            responses.touched(at: SIMD2(120, 340))
            #expect(reader.samples.count == 1)
            #expect(responses.moment(at: .now).touch.w == 1)
        }

        @Test @MainActor func theSwitchIsOnUntilThePersonTurnsItOff() {
            let preferences = NativeDevicePreferences(store: NativeMemoryPreferenceStore())
            #expect(preferences.tiltAndTouchEffects)
            preferences.tiltAndTouchEffects = false
            #expect(!preferences.tiltAndTouchEffects)
        }

        @Test(arguments: [
            (UIInterfaceOrientation.portrait, SIMD3(0.0, -1.0, 0.0), SIMD3(1.0, 0.0, 0.0)),
            (.landscapeRight, SIMD3(-1.0, 0.0, 0.0), SIMD3(0.0, -1.0, 0.0)),
            (.portraitUpsideDown, SIMD3(0.0, 1.0, 0.0), SIMD3(-1.0, 0.0, 0.0)),
            (.landscapeLeft, SIMD3(1.0, 0.0, 0.0), SIMD3(0.0, 1.0, 0.0)),
        ])
        @MainActor func aLeanToASideOfTheScreenIsTheSameInEachOrientation(
            hold: (orientation: UIInterfaceOrientation, down: SIMD3<Double>, right: SIMD3<Double>)
        ) throws {
            let back = SIMD3(0.0, 0.0, -1.0)
            #expect(LumenOpticsResponses.turned(hold.down, to: hold.orientation) == SIMD3(0, -1, 0))
            #expect(LumenOpticsResponses.turned(hold.right, to: hold.orientation) == SIMD3(1, 0, 0))
            #expect(LumenOpticsResponses.turned(back, to: hold.orientation) == back)
            for side in [1.0, -1.0] {
                let reader = LumenLoopTestReader()
                let responses = LumenOpticsResponses(motion: reader)
                responses.start()
                let sample = try #require(reader.samples.values.first)
                sample(hold.down, hold.orientation, 10)
                #expect(responses.moment(at: .now).tilt == .zero)
                sample(hold.down * cos(0.2) + hold.right * (side * sin(0.2)), hold.orientation, 10.5)
                let tilt = responses.moment(at: .now).tilt
                #expect(tilt.x * side > 0.05 && tilt.x * side < 0.2)
                #expect(abs(tilt.y) < 1e-9)
            }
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
        var samples: [ObjectIdentifier: Sample] = [:]

        func start(_ owner: ObjectIdentifier, sample: @escaping Sample) {
            samples[owner] = sample
        }

        func stop(_ owner: ObjectIdentifier) {
            samples[owner] = nil
        }
    }
#endif
