#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab goal math (docs/design/lumen-elements-goal.md)")
    struct LumenLabGoalMathTests {
        static let fractions = Array(stride(from: 0.001, through: 0.999, by: 0.001))
        static let phases = Array(stride(from: 0.0, through: 1.0, by: 0.01))

        @Test("A bundle below its target never shows more than the funded share and keeps a dark part")
        func bundleKeepsTheGap() {
            for length in [120.0, 300.0, 700.0] {
                for fraction in Self.fractions {
                    let rest = LumenLabGoalMath.rest(fraction: fraction, length: length)
                    #expect(rest <= fraction)
                    #expect((1 - rest) * length >= LumenLabGoalMath.gap - 1e-9)
                }
                #expect(LumenLabGoalMath.rest(fraction: 1, length: length) == 1)
                #expect(LumenLabGoalMath.rest(fraction: 1.4, length: length) == 1)
            }
            #expect(LumenLabGoalMath.rest(fraction: 0, length: 300) == 0)
            #expect(LumenLabGoalMath.rest(fraction: .nan, length: 300) == 0)
            #expect(LumenLabGoalMath.rest(fraction: 0.92, length: 300) == 0.92)
        }

        @Test("The lens gathers the threads to one point, and no thread crosses another thread")
        func lensGathersTheThreads() {
            let levels = (0..<24).map { Double($0) * 2.5 }
            let center = 28.75
            for place in Self.phases where place <= LumenLabGoalMath.lensPlace {
                #expect(levels.map { LumenLabGoalMath.level($0, center: center, place: place) } == levels)
            }
            for place in Self.phases where place > LumenLabGoalMath.lensPlace && place < 1 {
                let gathered = levels.map { LumenLabGoalMath.level($0, center: center, place: place) }
                #expect(zip(gathered, gathered.dropFirst()).allSatisfy { $0 < $1 })
            }
            for level in levels {
                #expect(abs(LumenLabGoalMath.level(level, center: center, place: 1) - center) < 1e-9)
            }
        }

        @Test("A compact mark with the lens at its start gathers from the start and keeps its smaller gap")
        func compactMarkGathersFromTheStart() {
            let levels = (0..<9).map { Double($0) * 4 }
            let center = 16.0
            #expect(levels.map { LumenLabGoalMath.level($0, center: center, place: 0, lens: 0) } == levels)
            for place in Self.phases where place > 0 && place < 1 {
                let gathered = levels.map { LumenLabGoalMath.level($0, center: center, place: place, lens: 0) }
                #expect(zip(gathered, gathered.dropFirst()).allSatisfy { $0 < $1 })
                #expect(gathered[8] - gathered[0] < levels[8] - levels[0])
            }
            for fraction in Self.fractions {
                let rest = LumenLabGoalMath.rest(fraction: fraction, length: 63, gap: 6)
                #expect(rest <= fraction)
                #expect((1 - rest) * 63 >= 6 - 1e-9)
            }
        }

        @Test("The mark closes only at the end of the close, also when the spring goes past its end")
        func closeEndsAtTheTarget() {
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 0) == 0.92)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 1) == 1)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: 1.08) == 1)
            #expect(LumenLabGoalMath.shown(rest: 0.92, closing: -0.2) == 0.92)
            for phase in Self.phases.dropLast() {
                #expect(LumenLabGoalMath.shown(rest: 0.92, closing: phase) < 1)
            }
        }

        @Test("The front starts before the target point, never goes back, and leaves the card")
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
