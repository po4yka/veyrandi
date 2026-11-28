#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab goal math (docs/design/lumen-elements-goal.md)")
    struct LumenLabGoalMathTests {
        static let fractions = Array(stride(from: 0.0, through: 0.999, by: 0.001))
        static let phases = Array(stride(from: 0.0, through: 1.0, by: 0.01))

        @Test("The lit rays never state more than the funded share, and one ray stays dark below the target")
        func raysKeepTheGap() {
            let count = LumenLabGoalMath.rays
            for fraction in Self.fractions {
                let lit = LumenLabGoalMath.lit(fraction: fraction)
                #expect(Double(lit) / Double(count) <= fraction + 1e-9)
                #expect(lit < count)
            }
            #expect(LumenLabGoalMath.lit(fraction: 0) == 0)
            #expect(LumenLabGoalMath.lit(fraction: 0.92) == 46)
            #expect(LumenLabGoalMath.lit(fraction: 1) == count)
            #expect(LumenLabGoalMath.lit(fraction: 1.4) == count)
            #expect(LumenLabGoalMath.lit(fraction: .nan) == 0)
        }

        @Test("The ring closes only at the end of the close, also when the spring goes past its end")
        func closeEndsAtTheTarget() {
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 0) == 0.92)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 1) == 1)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 1.08) == 1)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: -0.2) == 0.92)
            for phase in Self.phases.dropLast() {
                #expect(LumenLabGoalMath.shown(rest: 0.92, closing: phase) < 1)
                #expect(LumenLabGoalMath.percent(fraction: 0.92, closing: phase) <= 99)
            }
            #expect(LumenLabGoalMath.percent(fraction: 0.92, closing: 0) == 92)
            #expect(LumenLabGoalMath.percent(fraction: 0.92, closing: 1) == 100)
        }

        @Test("The front starts before the closure point, never goes back, and leaves the card")
        func frontCrossesTheCard() {
            let reach = LumenLabGoalMath.reach(originX: 66, originY: 23, width: 362, height: 132)
            #expect(abs(reach - (296.0 * 296.0 + 109.0 * 109.0).squareRoot()) < 1e-9)
            let fronts = Self.phases.map { LumenLabGoalMath.front(phase: $0, reach: reach) }
            #expect(fronts.first == -LumenLabGoalMath.bandWidth)
            #expect(abs((fronts.last ?? 0) - reach - LumenLabGoalMath.bandWidth) < 1e-9)
            #expect(zip(fronts, fronts.dropFirst()).allSatisfy { $0 < $1 })
        }

        @Test("The film and the caustic have no value before the pass and after it")
        func passLeavesNothing() {
            for phase in [-0.5, 0, 1, 1.5] {
                #expect(LumenLabGoalMath.strength(phase: phase) == 0)
                #expect(LumenLabGoalMath.pulse(phase: phase) == 0)
            }
            for phase in Self.phases {
                #expect((0...1).contains(LumenLabGoalMath.strength(phase: phase)))
                #expect((0...1).contains(LumenLabGoalMath.pulse(phase: phase)))
            }
            #expect(LumenLabGoalMath.strength(phase: 0.5) == 1)
            #expect(abs(LumenLabGoalMath.pulse(phase: LumenLabGoalMath.pulsePeak) - 1) < 1e-9)
        }
    }
#endif
