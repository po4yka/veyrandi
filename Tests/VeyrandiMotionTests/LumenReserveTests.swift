import Testing

@testable import VeyrandiUI

@Suite("Lumen reserve math")
struct LumenReserveTests {
    static let count = LumenHeroThreads.count

    static func spent(_ factor: Double) -> [Double] {
        let daily: [Double] = [22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24]
        var sum = 0.0
        return daily.map { day in
            sum += day * factor
            return sum
        }
    }

    @Test("The count of lit threads is the remaining part of the limit")
    func lit() {
        let reserve = LumenReserve(limit: 1200, days: 30, spent: [100, 300, 600, 1150, 1300])
        #expect(reserve.lit(spent: 0) == Self.count)
        #expect(reserve.lit(spent: 1) == Self.count - 1)
        #expect(reserve.lit(spent: 600) == 12)
        #expect(reserve.lit(spent: 1199) == 1)
        #expect(reserve.lit(spent: 1200) == 0)
        #expect(reserve.isOver)
        #expect(!LumenReserve(limit: 1200, days: 30, spent: [100]).isOver)
        #expect(!LumenReserve(limit: 0, days: 30, spent: [100]).hasData)
        #expect(!LumenReserve(limit: 1200, days: 30, spent: []).hasData)
    }

    @Test("The threads below the baseline stay inside the exact edge, with one thread at least")
    func overs() {
        let reserve = LumenReserve(limit: 1200, days: 30, spent: [500, 1201, 1252.8, 1330, 9000])
        #expect(reserve.overs(spent: 1200) == 0)
        #expect(reserve.overs(spent: 1201) == 1)
        #expect(reserve.overs(spent: 1252.8) == 1)
        #expect(reserve.overs(spent: 1330) == 3)
        #expect(reserve.overs(spent: 9000) == LumenReserve.overLimit)
        #expect(reserve.overs(spent: 1e30) == LumenReserve.overLimit)
        #expect(reserve.lit(spent: -1e30) == Self.count)
        #expect(reserve.depth(600) == 12)
        #expect(reserve.depth(1250) == 25)
        #expect(reserve.depth(90000) == Double(Self.count + LumenReserve.overLimit))
    }

    @Test("The thread edge goes through each day total and never goes back")
    func flow() {
        let spent = [22.0, 22, 57, 75, 75, 139, 151, 192, 201, 201, 228, 283]
        let flow = LumenReserveFlow(spent: spent)
        for (day, amount) in spent.enumerated() {
            #expect(abs(flow.amount(at: Double(day + 1)) - amount) < 1e-9)
        }
        #expect(flow.amount(at: 0) == 0)
        let samples = stride(from: 0.0, through: Double(spent.count), by: 0.05).map(flow.amount)
        #expect(zip(samples, samples.dropFirst()).allSatisfy { $0 <= $1 + 1e-9 })
        #expect(abs(flow.amount(at: 1.5) - 22) < 1e-9)
        for amount in [1.0, 22, 60, 140, 283] {
            #expect(flow.day(reaching: amount).map { abs(flow.amount(at: $0) - amount) < 1e-6 } == true)
        }
        #expect(flow.day(reaching: 284) == nil)
        #expect(LumenReserveFlow(spent: []).amount(at: 3) == 0)
    }

    @Test("A thread stops inside the day that took its part, and the stops go in order", arguments: [1.0, 1.9, 2.9])
    func ends(factor: Double) {
        let reserve = LumenReserve(limit: 1200, days: 30, spent: Self.spent(factor))
        let ends = reserve.ends
        for thread in 0..<Self.count {
            guard let day = reserve.spent.firstIndex(where: { reserve.lit(spent: $0) <= thread }) else {
                #expect(ends[thread] == nil)
                continue
            }
            let last = thread == Self.count - 1 ? Double(reserve.elapsed) : Double(day + 1)
            #expect(ends[thread].map { $0 >= Double(day) - 1e-6 && $0 <= last + 1e-6 } == true)
        }
        let stops = ends.map { $0 ?? Double(reserve.elapsed) }
        #expect(zip(stops, stops.dropFirst()).allSatisfy { $0 >= $1 - 1e-6 })
        #expect(ends.filter { $0 == nil }.count == reserve.lit(spent: reserve.total))
        let starts = reserve.starts
        #expect(starts.count == reserve.overs(spent: reserve.total))
        #expect(zip(starts, starts.dropFirst()).allSatisfy { $0 <= $1 + 1e-6 })
        #expect(starts.allSatisfy { $0 <= Double(reserve.elapsed) })
    }

    @Test("With no even pace line, the tracks end on a straight wedge")
    func straightTracks() {
        let reserve = LumenReserve(limit: 1200, days: 30, spent: [40])
        #expect(reserve.evenAmount(at: 15) == 600)
        #expect(reserve.evenAmount(at: 99) == 1200)
        #expect(abs(reserve.trackEnd(0) - 30) < 1e-9)
        #expect(abs(reserve.trackEnd(Self.count - 1) - 30 * 0.5 / 24) < 1e-9)
        let ends = (0..<Self.count).map(reserve.trackEnd)
        #expect(zip(ends, ends.dropFirst()).allSatisfy { $0 > $1 })
        #expect(abs(reserve.pace - 1) < 1e-9)
        #expect(LumenReserve(limit: 1200, days: 0, spent: [40]).trackEnd(3) == 0)
    }

    @Test("A planned payment takes its threads inside its own day")
    func plannedTracks() {
        var even = (1...10).map { Double($0) * 60 }
        for day in 4..<10 { even[day] += 600 }
        let reserve = LumenReserve(limit: 1200, days: 10, spent: [50, 100], even: even)
        #expect(reserve.evenAmount(at: 4) == 240)
        #expect(reserve.evenAmount(at: 5) == 900)
        #expect(reserve.evenAmount(at: 4.5) == 570)
        #expect(reserve.evenAmount(at: 10) == 1200)
        let inside = (0..<Self.count).map(reserve.trackEnd).filter { $0 > 4 && $0 < 5 }
        #expect(inside.count == 13)
        let ends = (0..<Self.count).map(reserve.trackEnd)
        #expect(zip(ends, ends.dropFirst()).allSatisfy { $0 >= $1 })
        #expect(abs(reserve.pace - 100.0 / 120) < 1e-9)
        #expect(LumenReserve(limit: 1200, days: 10, spent: [50], even: [1, 2]).evenAmount(at: 5) == 600)
    }

    @Test("A change of the data moves only the level of the last day and the limit")
    func settling() {
        let reserve = LumenReserve(
            limit: 1200, days: 30, spent: [100, 300, 420], even: (1...30).map { Double($0) * 40 })
        #expect(reserve.settling(total: 420, limit: 1200) == reserve)
        #expect(reserve.settling(total: 360, limit: 1200).spent == [100, 300, 360])
        #expect(reserve.settling(total: 200, limit: 1200).spent == [100, 300, 300])
        let raised = reserve.settling(total: 420, limit: 1500)
        #expect(raised.limit == 1500)
        #expect(raised.evenAmount(at: 30) == 1500)
        #expect(LumenReserve(limit: 1200, days: 30, spent: []).settling(total: 5, limit: 900).spent.isEmpty)
    }
}
