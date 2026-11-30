import Testing
@testable import VeyrandiUI

@Suite("Lumen goal mark math (docs/design/lumen-elements-goal.md)")
struct LumenGoalMathTests {
    static let fractions = Array(stride(from: 0.001, through: 0.999, by: 0.001))
    static let phases = Array(stride(from: 0.0, through: 1.0, by: 0.01))

    @Test("A bundle below its target never shows more than the funded share and keeps a dark part")
    func bundleKeepsTheGap() {
        for length in [120.0, 300.0, 700.0] {
            for fraction in Self.fractions {
                let rest = LumenGoalMath.rest(fraction: fraction, length: length)
                #expect(rest <= fraction)
                #expect((1 - rest) * length >= LumenGoalMath.gap - 1e-9)
            }
            #expect(LumenGoalMath.rest(fraction: 1, length: length) == 1)
            #expect(LumenGoalMath.rest(fraction: 1.4, length: length) == 1)
        }
        #expect(LumenGoalMath.rest(fraction: 0, length: 300) == 0)
        #expect(LumenGoalMath.rest(fraction: .nan, length: 300) == 0)
        #expect(LumenGoalMath.rest(fraction: 0.92, length: 300) == 0.92)
    }

    @Test("The lens gathers the threads to one point, and no thread crosses another thread")
    func lensGathersTheThreads() {
        let levels = (0..<24).map { Double($0) * 2.5 }
        let center = 28.75
        for place in Self.phases where place <= LumenGoalMath.lensPlace {
            #expect(levels.map { LumenGoalMath.level($0, center: center, place: place) } == levels)
        }
        for place in Self.phases where place > LumenGoalMath.lensPlace && place < 1 {
            let gathered = levels.map { LumenGoalMath.level($0, center: center, place: place) }
            #expect(zip(gathered, gathered.dropFirst()).allSatisfy { $0 < $1 })
        }
        for level in levels {
            #expect(abs(LumenGoalMath.level(level, center: center, place: 1) - center) < 1e-9)
        }
    }

    @Test("The compact mark of the tile gathers behind its lens and keeps its smaller gap")
    func compactMarkKeepsItsGap() {
        let shape = LumenGoalShape.tile
        let levels = (0..<shape.count).map { Double($0) * Double(shape.pitch) }
        let center = (levels[0] + levels[shape.count - 1]) / 2
        for place in Self.phases where place > shape.lens && place < 1 {
            let gathered = levels.map { LumenGoalMath.level($0, center: center, place: place, lens: shape.lens) }
            #expect(zip(gathered, gathered.dropFirst()).allSatisfy { $0 < $1 })
            #expect(gathered[shape.count - 1] - gathered[0] < levels[shape.count - 1] - levels[0])
        }
        for fraction in Self.fractions {
            let rest = LumenGoalMath.rest(fraction: fraction, length: 134, gap: shape.gap)
            #expect(rest <= fraction)
            #expect((1 - rest) * 134 >= shape.gap - 1e-9)
        }
    }

    @Test("A goal at 99 percent stays open, a reached goal closes, and 60 percent keeps its proportion")
    func tileMarkKeepsIncompleteProgressOpen() {
        let shape = LumenGoalShape.tile
        #expect(shape.count == 10)
        #expect(shape.gap == 8)
        for fraction in [0.99, 0.996, Double(1).nextDown] {
            let rest = LumenGoalMath.rest(fraction: fraction, length: 134, gap: shape.gap)
            #expect(rest < 1)
            #expect((1 - rest) * 134 >= 8 - 1e-9)
        }
        for fraction in [1.0, 1.12] {
            #expect(LumenGoalMath.rest(fraction: fraction, length: 134, gap: shape.gap) == 1)
        }
        #expect(LumenGoalMath.rest(fraction: 0.6, length: 134, gap: shape.gap) == 0.6)
        for fraction in [0.0, -0.4, Double.nan, Double.infinity, -Double.infinity] {
            #expect(LumenGoalMath.rest(fraction: fraction, length: 134, gap: shape.gap) == 0)
        }
        for length in [0.0, -134.0, Double.nan] {
            #expect(LumenGoalMath.rest(fraction: 0.6, length: length, gap: shape.gap) == 0)
        }
    }

    @Test("The entrance of a tile grows the light and never shows more than the rest state")
    func entranceGrowsTheLight() {
        #expect(LumenGoalMath.lit(rest: 0.55, closing: 0, growth: 0) == 0)
        #expect(LumenGoalMath.lit(rest: 0.55, closing: 0, growth: 1) == 0.55)
        #expect(LumenGoalMath.lit(rest: 0.55, closing: 0, growth: 1.3) == 0.55)
        #expect(LumenGoalMath.lit(rest: 0.55, closing: 0, growth: -0.2) == 0)
        #expect(LumenGoalMath.lit(rest: 1, closing: 0, growth: 1) == 1)
        let grown = Self.phases.map { LumenGoalMath.lit(rest: 0.55, closing: 0, growth: $0) }
        #expect(zip(grown, grown.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test("The mark closes only at the end of the close, also when the spring goes past its end")
    func closeEndsAtTheTarget() {
        #expect(LumenGoalMath.shown(rest: 0.92, closing: 0) == 0.92)
        #expect(LumenGoalMath.shown(rest: 0.92, closing: 1) == 1)
        #expect(LumenGoalMath.shown(rest: 0.92, closing: 1.08) == 1)
        #expect(LumenGoalMath.shown(rest: 0.92, closing: -0.2) == 0.92)
        for phase in Self.phases.dropLast() {
            #expect(LumenGoalMath.shown(rest: 0.92, closing: phase) < 1)
        }
    }

    @Test("The front starts before the target point, never goes back, and leaves the card")
    func frontCrossesTheCard() {
        let reach = LumenGoalMath.reach(originX: 66, originY: 23, width: 362, height: 132)
        #expect(abs(reach - (296.0 * 296.0 + 109.0 * 109.0).squareRoot()) < 1e-9)
        let fronts = Self.phases.map { LumenGoalMath.front(phase: $0, reach: reach) }
        #expect(fronts.first == -LumenGoalMath.bandWidth)
        #expect(abs((fronts.last ?? 0) - reach - LumenGoalMath.bandWidth) < 1e-9)
        #expect(zip(fronts, fronts.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test("The film and the caustic have no value before the pass and after it")
    func passLeavesNothing() {
        for phase in [-0.5, 0, 1, 1.5] {
            #expect(LumenGoalMath.strength(phase: phase) == 0)
            #expect(LumenGoalMath.pulse(phase: phase) == 0)
        }
        for phase in Self.phases {
            #expect((0...1).contains(LumenGoalMath.strength(phase: phase)))
            #expect((0...1).contains(LumenGoalMath.pulse(phase: phase)))
        }
        #expect(LumenGoalMath.strength(phase: 0.5) == 1)
        #expect(abs(LumenGoalMath.pulse(phase: LumenGoalMath.pulsePeak) - 1) < 1e-9)
    }
}
