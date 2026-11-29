#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab reserve variants (docs/design/lumen-elements-reserve.md)")
    struct LumenLabReserveTests {
        static let count = LumenLabThread.count

        @Test("The threads ahead of the even pace agree with the mood")
        func ahead() {
            for total in stride(from: 0.0, through: 1500, by: 37) {
                let reserve = LumenLabReserve(limit: 1200, days: 30, spent: Array(repeating: total, count: 12))
                #expect(reserve.even == 480)
                switch reserve.mood {
                case .surplus: #expect(reserve.ahead >= 0)
                case .neutral: #expect(reserve.ahead <= 0)
                case .deficit: #expect(reserve.lit(spent: reserve.total) == 0)
                }
            }
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [0, 0, 0]).ahead == 2)
            #expect(LumenLabReserve(limit: 1200, days: 0, spent: []).even == 0)
        }

        @Test("A track of the wedge ends on the even pace line")
        func wedge() {
            let reserve = LumenLabReserve(limit: 1200, days: 30, spent: [100])
            let days = (0..<Self.count).map(reserve.evenDay)
            #expect(days.allSatisfy { $0 > 0 && $0 < 30 })
            #expect(zip(days, days.dropFirst()).allSatisfy { $0 > $1 })
            for (thread, day) in days.enumerated() {
                let left = Double(Self.count) * (1 - day / 30)
                #expect(abs(left - (Double(thread) + 0.5)) < 1e-9)
            }
        }

        @Test("The edge has one scale above and below the baseline")
        func depth() {
            let reserve = LumenLabReserve(limit: 1200, days: 30, spent: [100])
            #expect(reserve.depth(0) == 0)
            #expect(reserve.depth(600) == 12)
            #expect(reserve.depth(1200) == 24)
            #expect(reserve.depth(1250) == 25)
            #expect(reserve.depth(9000) == Double(Self.count + LumenLabReserve.overLimit))
            #expect(reserve.depth(-5) == 0)
            #expect(LumenLabReserve(limit: 0, days: 30, spent: []).depth(50) == 0)
        }

        @Test("The crossing is the first day over the limit")
        func crossing() {
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [500, 1200, 1250, 1300]).crossing == 2)
            #expect(LumenLabReserve(limit: 1200, days: 30, spent: [500, 1200]).crossing == nil)
        }

        @Test("The threads below the baseline stay inside the exact edge, with one thread at least")
        func overs() {
            let reserve = LumenLabReserve(limit: 1200, days: 30, spent: [500, 1201, 1252.8, 1330, 9000])
            #expect(reserve.overs(spent: 1200) == 0)
            #expect(reserve.overs(spent: 1201) == 1)
            #expect(reserve.overs(spent: 1252.8) == 1)
            #expect(reserve.overs(spent: 1330) == 3)
            #expect(reserve.overs(spent: 9000) == LumenLabReserve.overLimit)
            #expect(reserve.oversDay(0) == reserve.crossing)
            #expect(reserve.oversDay(2) == 3)
            #expect(reserve.oversDay(LumenLabReserve.overLimit) == nil)
            let amounts = Array(stride(from: 1201.0, through: 1700, by: 7))
            let counts = amounts.map { reserve.overs(spent: $0) }
            #expect(zip(counts, counts.dropFirst()).allSatisfy { $0 <= $1 })
            #expect(zip(amounts, counts).allSatisfy { $1 >= 1 && $1 <= reserve.over(spent: $0) })
            #expect(counts.first == 1 && counts.last == LumenLabReserve.overLimit)
        }

        @Test("A spent thread takes the category with the largest part of its share")
        func takers() {
            let reserve = LumenLabReserve(limit: 240, days: 30, spent: [120, 180, 186])
            let spend = LumenLabReserveSpend(reserve: reserve, parts: [[120, 0], [0, 60], [6, 0]])
            let takers = spend.takers
            #expect(reserve.lit(spent: reserve.total) == 5)
            #expect(takers[0..<5].allSatisfy { $0 == nil })
            #expect(takers[5] == 0)
            #expect(takers[6..<12].allSatisfy { $0 == 1 })
            #expect(takers[12...].allSatisfy { $0 == 0 })
        }

        @Test("A mixed share goes to its largest category, and a tie goes to the first one")
        func mixedTakers() {
            let reserve = LumenLabReserve(limit: 240, days: 30, spent: [10])
            #expect(LumenLabReserveSpend(reserve: reserve, parts: [[4, 6]]).taker(Self.count - 1) == 1)
            #expect(LumenLabReserveSpend(reserve: reserve, parts: [[5, 5]]).taker(Self.count - 1) == 0)
            #expect(LumenLabReserveSpend(reserve: reserve, parts: [[4, 6]]).taker(0) == nil)
            #expect(LumenLabReserveSpend(reserve: reserve, parts: []).taker(Self.count - 1) == nil)
        }

        @Test(
            "The overlay band covers 25 percent at most and keeps a lit thread stronger", arguments: [0.04, 0.14, 0.2])
        func band(width: Double) {
            for tilt in LumenLabMathTests.tilts {
                for place in LumenLabMathTests.places {
                    let cover = LumenLabReserveBand.cover(at: place, tilt: tilt, width: width)
                    #expect(cover >= 0 && cover <= LumenHeroBand.limit + 1e-9)
                    #expect(LumenLabReserveBand.strength(LumenLabThread.lit, cover: cover) > LumenLabThread.out)
                }
            }
        }

        @Test("A stronger band keeps the order of a lit thread and a track", arguments: [0.15, 0.25, 0.4, 0.9])
        func bandLimits(limit: Double) {
            let most = min(limit, LumenLabReserveBand.limits.upperBound)
            #expect(LumenLabReserveBand.limits.contains(LumenLabReserveBand.chosen))
            for tilt in LumenLabMathTests.tilts {
                for place in LumenLabMathTests.places {
                    let cover = LumenLabReserveBand.cover(at: place, tilt: tilt, limit: limit)
                    #expect(cover >= 0 && cover <= most + 1e-9)
                    #expect(LumenLabReserveBand.strength(LumenLabThread.lit, cover: cover) > LumenLabThread.out)
                }
            }
        }

        @Test("The light of a short thread stays on the thread and has a length that a person can see")
        func run() {
            for (start, end) in [(200.0, 213.0), (0.0, 240.0), (100.0, 104.0)] {
                var seen = 0.0
                for turn in stride(from: 0.0, through: 1.0, by: 0.02) {
                    guard let span = LumenLabReserveRun.span(turn: turn, start: start, end: end) else { continue }
                    #expect(span.lowerBound >= start && span.upperBound <= end)
                    seen = max(seen, span.upperBound - span.lowerBound)
                }
                #expect(seen >= min(end - start, LumenLabReserveRun.least) - 1e-9)
            }
            #expect(LumenLabReserveRun.span(turn: 0, start: 0, end: 240) == nil)
            #expect(LumenLabReserveRun.span(turn: 0.5, start: 10, end: 10) == nil)
        }

        @Test("The thread edge goes through each day total and never goes back")
        func flowCurve() {
            let spent = [22.0, 22, 57, 75, 75, 139, 151, 192, 201, 201, 228, 283]
            let flow = LumenLabReserveFlow(spent: spent)
            for (day, amount) in spent.enumerated() {
                #expect(abs(flow.amount(at: Double(day + 1)) - amount) < 1e-9)
            }
            #expect(flow.amount(at: 0) == 0)
            let samples = stride(from: 0.0, through: Double(spent.count), by: 0.05).map(flow.amount)
            #expect(zip(samples, samples.dropFirst()).allSatisfy { $0 <= $1 + 1e-9 })
            #expect(abs(flow.amount(at: 1.5) - 22) < 1e-9)
            #expect(abs(flow.amount(at: 4.6) - 75) < 1e-9)
            for amount in [1.0, 22, 60, 140, 283] {
                let day = flow.day(reaching: amount)
                #expect(day.map { abs(flow.amount(at: $0) - amount) < 1e-6 } == true)
            }
            #expect(flow.day(reaching: 284) == nil)
            #expect(LumenLabReserveFlow(spent: []).amount(at: 3) == 0)
        }

        @Test(
            "A thread of the thread edge stops inside the day on which the step edge stops it",
            arguments: [1.0, 1.9, 2.9])
        func flowEnds(factor: Double) {
            let daily: [Double] = [22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24]
            var sum = 0.0
            let spent = daily.map { day -> Double in
                sum += day * factor
                return sum
            }
            let reserve = LumenLabReserve(limit: 1200, days: 30, spent: spent)
            let ends = reserve.ends(flow: true)
            #expect(reserve.ends(flow: false) == (0..<Self.count).map { reserve.outDay($0).map(Double.init) })
            for thread in 0..<Self.count {
                guard let day = reserve.outDay(thread) else {
                    #expect(ends[thread] == nil)
                    continue
                }
                let last = thread == Self.count - 1 ? Double(reserve.elapsed) : Double(day + 1)
                #expect(ends[thread].map { $0 >= Double(day) - 1e-6 && $0 <= last + 1e-6 } == true)
            }
            let stops = ends.map { $0 ?? Double(reserve.elapsed) }
            #expect(zip(stops, stops.dropFirst()).allSatisfy { $0 >= $1 - 1e-6 })
            #expect(ends.filter { $0 == nil }.count == reserve.lit(spent: reserve.total))
            let starts = reserve.starts(flow: true)
            #expect(starts.count == reserve.overs(spent: reserve.total))
            #expect(zip(starts, starts.dropFirst()).allSatisfy { $0 <= $1 + 1e-6 })
            #expect(starts.allSatisfy { $0 <= Double(reserve.elapsed) })
        }

        @Test("Each new variant has a name, and the wedge and the carry cut the tracks")
        func variants() {
            #expect(LumenLabReserveVariant.allCases.filter(\.wedge) == [.wedge, .carry])
            #expect(LumenLabReserveVariant.allCases.filter(\.strata) == [.strata, .wedge, .carry])
            #expect(LumenLabReserveVariant.allCases.filter(\.carry) == [.carry])
            #expect(LumenLabReserveVariant(rawValue: "glow") == .glow)
        }
    }
#endif
