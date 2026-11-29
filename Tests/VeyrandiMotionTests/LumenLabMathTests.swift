#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab math (docs/design/lumen-elements-plan.md)")
    struct LumenLabMathTests {
        static let tilts = Array(stride(from: -1.0, through: 1.0, by: 0.05))
        static let places = Array(stride(from: 0.0, through: 1.0, by: 0.01))

        @Test("The highlight band changes a thread by 25 percent at most", arguments: [false, true])
        func bandLimit(dark: Bool) {
            for tilt in Self.tilts {
                for place in Self.places {
                    for base in [LumenLabThread.lit, LumenLabThread.out, 0.5] {
                        let gain = LumenHeroBand.gain(at: place, tilt: tilt)
                        let change = abs(LumenHeroBand.strength(base, gain: gain, dark: dark) - base) / base
                        #expect(change <= LumenHeroBand.limit + 1e-9)
                        #expect(change <= 0.25 + 1e-9)
                    }
                }
            }
        }

        @Test("A lit thread stays stronger than a thread with no light at each tilt", arguments: [false, true])
        func bandKeepsOrder(dark: Bool) {
            for tilt in Self.tilts {
                let gains = Self.places.map { LumenHeroBand.gain(at: $0, tilt: tilt) }
                let lit = gains.map { LumenHeroBand.strength(LumenLabThread.lit, gain: $0, dark: dark) }.min() ?? 0
                let out = gains.map { LumenHeroBand.strength(LumenLabThread.out, gain: $0, dark: dark) }.max() ?? 1
                #expect(lit > out)
            }
        }

        @Test("A narrow band keeps the limit and the order", arguments: [0.04, 0.08, 0.2])
        func bandWidths(width: Double) {
            for dark in [false, true] {
                for tilt in Self.tilts {
                    let gains = Self.places.map { LumenHeroBand.gain(at: $0, tilt: tilt, width: width) }
                    #expect(gains.allSatisfy { $0 >= 0 && $0 <= 1 })
                    let lit = gains.map { LumenHeroBand.strength(LumenLabThread.lit, gain: $0, dark: dark) }.min() ?? 0
                    let out = gains.map { LumenHeroBand.strength(LumenLabThread.out, gain: $0, dark: dark) }.max() ?? 1
                    #expect(lit > out)
                }
            }
        }

        @Test("The band stays on the bundle and follows the tilt")
        func bandCenter() {
            let centers = Self.tilts.map { LumenHeroBand.center(tilt: $0) }
            #expect(centers.allSatisfy { $0 >= 0 && $0 <= 1 })
            #expect(zip(centers, centers.dropFirst()).allSatisfy { $0 < $1 })
            #expect(LumenHeroBand.center(tilt: 4) == LumenHeroBand.center(tilt: 1))
        }

        @Test("The reserve counts its lit threads from the remaining part of the limit")
        func reserveThreads() {
            let reserve = LumenLabReserve(limit: 1200, days: 30, spent: [100, 300, 600, 1150, 1300])
            #expect(reserve.lit(spent: 0) == LumenLabThread.count)
            #expect(reserve.lit(spent: 1) == LumenLabThread.count - 1)
            #expect(reserve.lit(spent: 600) == 12)
            #expect(reserve.lit(spent: 1199) == 1)
            #expect(reserve.lit(spent: 1200) == 0)
            #expect(reserve.over(spent: 1200) == 0)
            #expect(reserve.over(spent: 1300) == 2)
            #expect(reserve.over(spent: 9000) == LumenLabReserve.overLimit)
            let days = (0..<LumenLabThread.count).map { reserve.outDay($0) ?? Int.max }
            #expect(zip(days, days.dropFirst()).allSatisfy { $0 >= $1 })
            #expect(days.last == 0)
            #expect(reserve.overDay(0) == 4)
            #expect(reserve.overDay(2) == nil)
        }

        @Test("The mood of Planning has three states by the pace")
        func reserveMood() {
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [20, 40, 60]).mood == .surplus)
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [40, 80, 120]).mood == .surplus)
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [100, 200, 300]).mood == .neutral)
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [500, 900, 1250]).mood == .deficit)
            #expect(LumenLabReserve(limit: 0, days: 30, spent: []).mood == .neutral)
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: []).mood == .neutral)
        }

        @Test("The speed of a running light stays between half and twice the base speed")
        func speeds() {
            #expect(LumenLabThread.speed(pace: 0) == 0.5)
            #expect(LumenLabThread.speed(pace: 1) == 1)
            #expect(LumenLabThread.speed(pace: 9) == 2)
            #expect(LumenLabHem.speed([]) == 0)
            #expect(LumenLabHem.speed([21000]) == 0)
            #expect(LumenLabHem.speed([100, 100, 100]) == 0.5)
            #expect(LumenLabHem.speed([100, 200]) == 2)
            let slow = LumenLabHem.speed([12000, 12100, 12200, 12300])
            let fast = LumenLabHem.speed([12000, 12500, 13100, 13800])
            #expect(slow > 0.5 && slow < fast && fast <= 2)
            #expect(LumenLabHem.speed([-900, -400]) == LumenLabHem.speed([900, 400]))
        }

        @Test("The mood of Capital reads the sign of the net worth")
        func hemMood() {
            #expect(LumenLabHem.mood(net: nil) == .neutral)
            #expect(LumenLabHem.mood(net: 0) == .surplus)
            #expect(LumenLabHem.mood(net: 12) == .surplus)
            #expect(LumenLabHem.mood(net: -1) == .deficit)
            #expect(LumenLabSnapshot(assets: 4000, liabilities: 9000).net == -5000)
        }
    }
#endif
