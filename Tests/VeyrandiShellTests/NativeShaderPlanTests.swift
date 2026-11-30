import Testing
import VeyrandiApplication

@testable import VeyrandiUI

@Suite("Shader effect rules")
struct NativeShaderPlanTests {
    @Test func frostPlaysOnlyWhenAmountsReturn() {
        #expect(NativeShaderPlan.playsFrost(wasHidden: true, isHidden: false))
        #expect(!NativeShaderPlan.playsFrost(wasHidden: false, isHidden: true))
        #expect(!NativeShaderPlan.playsFrost(wasHidden: false, isHidden: false))
        #expect(!NativeShaderPlan.playsFrost(wasHidden: true, isHidden: true))
    }

    @Test func unlockFrostPlaysWhenLockLifts() {
        #expect(NativeShaderPlan.playsUnlockFrost(wasLocked: true, isLocked: false))
        #expect(!NativeShaderPlan.playsUnlockFrost(wasLocked: false, isLocked: true))
    }

    @Test func inkBleedPlaysOnlyOnWithinToOverFlip() {
        #expect(NativeShaderPlan.playsInkBleed(from: .within, to: .over))
        #expect(!NativeShaderPlan.playsInkBleed(from: nil, to: .over))
        #expect(!NativeShaderPlan.playsInkBleed(from: .over, to: .over))
        #expect(!NativeShaderPlan.playsInkBleed(from: .over, to: .within))
        #expect(!NativeShaderPlan.playsInkBleed(from: .incomplete, to: .over))
    }

    @Test func aRunWaitsWhileItsViewIsCovered() {
        #expect(NativeShaderPlan.run(plays: true, held: false) == .now)
        #expect(NativeShaderPlan.run(plays: true, held: true) == .held)
        #expect(NativeShaderPlan.run(plays: false, held: true) == .still)
        #expect(NativeShaderPlan.run(plays: false, held: false) == .still)
    }

    @Test func lensOffsetFollowsRadiusAndScale() {
        let offset = NativeShaderPlan.lensSampleOffset(radius: 18, scale: 1.35)
        #expect(abs(offset - 18 * (1 - 1 / 1.35)) < 1e-9)
    }

    @Test func sweepRepeatsAndStandsStillWithReduceMotion() {
        #expect(NativeShaderPlan.sweepPhase(elapsed: 0.6, reduceMotion: false) == 0.5)
        #expect(abs(NativeShaderPlan.sweepPhase(elapsed: 1.8, reduceMotion: false) - 0.5) < 1e-9)
        #expect(NativeShaderPlan.sweepPhase(elapsed: 0.6, reduceMotion: true) == 0.4)
    }

    @Test func fractionClampsAndFinishesWithoutRun() {
        #expect(NativeShaderPlan.fraction(elapsed: nil, duration: 0.2) == 1)
        #expect(NativeShaderPlan.fraction(elapsed: 0.1, duration: 0.2) == 0.5)
        #expect(NativeShaderPlan.fraction(elapsed: 5, duration: 0.2) == 1)
    }
}
