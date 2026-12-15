import CoreGraphics
import Testing
@testable import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPresentation
@testable import VeyrandiUI

@Suite("Lumen spectrum math (docs/design/lumen-elements-spectrum.md)")
struct LumenSpectrumMathTests {
    static let sample = [752.5, 310.2, 188.4, 96.1, 83.77]
    static let sets: [[Double]] = [
        sample, [100], [96, 1, 1, 1, 1], [20, 20, 20, 20, 20], [50, 50], [40, 30, 20, 10], [70, 10, 10, 5, 5],
        [34, 33, 33], [60, 25, 10, 4, 1], [45, 45, 4, 3, 3], [55, 40, 2, 2, 1],
    ]
    static let widths = [320.0, 350, 362, 400, 520]

    static var layouts: [LumenSpectrumLayout] {
        sets.flatMap { amounts in
            widths.map { LumenSpectrumLayout(counts: LumenSpectrumShares.threads(amounts), width: $0, row: 44) }
        }
    }

    static func apart(_ first: [CGPoint], _ second: [CGPoint]) -> Double {
        var least = Double.infinity
        for point in first {
            for index in 1..<second.count {
                let (start, end) = (second[index - 1], second[index])
                let (run, rise) = (end.x - start.x, end.y - start.y)
                let size = run * run + rise * rise
                let part =
                    size > 0 ? min(max(((point.x - start.x) * run + (point.y - start.y) * rise) / size, 0), 1) : 0
                least = min(least, hypot(point.x - start.x - run * part, point.y - start.y - rise * part))
            }
        }
        return least
    }
    @Test("Each group with an amount has one thread or more, and the threads add up to 24")
    func threadCounts() {
        #expect(LumenSpectrumShares.threads(Self.sample) == [13, 5, 3, 2, 1])
        #expect(LumenSpectrumShares.threads([61, 25, 9, 4, 1]) == [14, 6, 2, 1, 1])
        #expect(LumenSpectrumShares.threads([96, 1, 1, 1, 1]) == [20, 1, 1, 1, 1])
        #expect(LumenSpectrumShares.threads([860, 420, 120, 22, 8.97]) == [13, 7, 2, 1, 1])
        #expect(LumenSpectrumShares.threads([100, 0]) == [24, 0])
        #expect(LumenSpectrumShares.threads([0, 0]) == [0, 0])
        for amounts in Self.sets {
            let counts = LumenSpectrumShares.threads(amounts)
            #expect(counts.reduce(0, +) == LumenHeroThreads.count)
            #expect(zip(amounts, counts).allSatisfy { $0 <= 0 || $1 >= 1 })
        }
    }

    @Test("The curve starts and ends level and rises without a turn back")
    func curve() {
        #expect(LumenSpectrumLayout.ease(0) == 0)
        #expect(abs(LumenSpectrumLayout.ease(1) - 1) < 1e-12)
        #expect(LumenSpectrumLayout.slope(0) == 0)
        #expect(LumenSpectrumLayout.slope(1) == 0)
        let parts = stride(from: 0.0, through: 1.0, by: 0.01).map { LumenSpectrumLayout.ease($0) }
        #expect(zip(parts, parts.dropFirst()).allSatisfy { $0 <= $1 })
        let step = 1e-5
        for part in stride(from: 0.05, through: 0.95, by: 0.05) {
            let rate = (LumenSpectrumLayout.ease(part + step) - LumenSpectrumLayout.ease(part - step)) / (2 * step)
            #expect(abs(rate - LumenSpectrumLayout.slope(part)) < 1e-4)
        }
    }

    @Test("No thread comes nearer to the next thread than one pitch")
    func threadsKeepTheirPitch() {
        for layout in Self.layouts {
            let threads = (0..<LumenHeroThreads.count).map { layout.fan($0) }
            for index in 1..<threads.count {
                let least = min(
                    Self.apart(threads[index - 1], threads[index]), Self.apart(threads[index], threads[index - 1]))
                #expect(least > LumenSpectrumLayout.pitch * 0.97)
            }
        }
    }

    @Test("Each thread stays in the mark and ends at the row of its group")
    func threadsEndAtTheirRows() {
        for layout in Self.layouts {
            #expect(layout.finish > layout.start(layout.shown[0]) + 80)
            for thread in 0..<LumenHeroThreads.count {
                let points = layout.fan(thread)
                #expect(points.allSatisfy { $0.y >= 1 && $0.y <= layout.height - 1 })
                #expect(zip(points, points.dropFirst()).allSatisfy { $0.x <= $1.x })
                let group = layout.group(of: thread)
                #expect(layout.band(group).contains(points[points.count - 1].y))
                #expect(layout.group(at: CGPoint(x: layout.finish + 20, y: points[points.count - 1].y)) == group)
                #expect(layout.group(at: points[points.count - 4]) == group)
            }
        }
    }

    @Test("A touch far from each group selects no group")
    func touchReach() {
        let layout = LumenSpectrumLayout(counts: LumenSpectrumShares.threads(Self.sample), width: 350, row: 44)
        #expect(layout.group(at: CGPoint(x: layout.start(4) + 10, y: 4)) == nil)
        #expect(layout.group(at: layout.fan(0)[20]) == 0)
    }

    @Test("The fan is not steeper than 45 degrees on a phone")
    func slopeLimit() {
        for layout in Self.layouts { #expect(layout.steepest < 1) }
        #expect(LumenSpectrumLayout(counts: [13, 5, 3, 2, 1], width: 350, row: 80).steepest >= 1)
    }

    @Test("The hidden form has the same geometry for each set of amounts")
    func hiddenLeaksNothing() {
        #expect(LumenSpectrumShares.hidden(groups: 5) == [5, 5, 5, 5, 4])
        #expect(LumenSpectrumShares.hidden(groups: 1) == [LumenHeroThreads.count])
        #expect(LumenSpectrumShares.state(hidden: true, amounts: [1, 2], percents: true) == .hidden)
        #expect(LumenSpectrumShares.state(hidden: true, amounts: [nil, -2], percents: false) == .hidden)
    }

    @Test("The state follows the amounts")
    func states() {
        #expect(LumenSpectrumShares.state(hidden: false, amounts: [], percents: true) == .empty)
        #expect(LumenSpectrumShares.state(hidden: true, amounts: [], percents: true) == .empty)
        #expect(LumenSpectrumShares.state(hidden: false, amounts: [3, 1], percents: true) == .shares)
        #expect(LumenSpectrumShares.state(hidden: false, amounts: [3, nil], percents: true) == .incomplete)
        #expect(LumenSpectrumShares.state(hidden: false, amounts: [3, 1], percents: false) == .incomplete)
        #expect(LumenSpectrumShares.state(hidden: false, amounts: [3, -1], percents: false) == .negative)
        #expect(!LumenSpectrumState.negative.hasFan && LumenSpectrumState.hidden.hasFan)
    }

    @Test("A place on a track follows its length and goes on level past each end")
    func track() {
        let track = LumenSpectrumTrack(points: [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10, y: 10)])
        #expect(track.total == 20)
        #expect(track.place(5) == CGPoint(x: 5, y: 0))
        #expect(track.place(15) == CGPoint(x: 10, y: 5))
        #expect(track.place(-4) == CGPoint(x: -4, y: 0))
        #expect(track.place(26) == CGPoint(x: 16, y: 10))
    }

    @Test("The spectrum takes the groups of the category strip, and their whole percents add up to 100")
    func grouping() throws {
        let amounts = ["752.50", "310.20", "188.40", "96.10", "50.00", "33.77"]
        let all = try amounts.map {
            NativeOverviewCategory(
                categoryID: EntityID(), isOther: false, name: $0,
                amount: ExactQuantity(value: ExactRational(try ExactDecimal($0)), unit: .money(.eur)), share: nil,
                percent: nil, compactPercent: nil, eventIDs: [], complete: true, isEstimated: false)
        }
        let groups = try #require(NativeOverviewProjection.chartCategoriesIfAvailable(all))
        #expect(groups.count == 5)
        #expect(groups.prefix(4).map(\.name) == Array(amounts.prefix(4)))
        #expect(groups[4].isOther)
        let percents = groups.compactMap { $0.compactPercent.map { NativeChartValue.plotted($0) } }
        #expect(percents == [52, 22, 13, 7, 6])
        let weights = groups.compactMap { OverviewChartGeometry.number($0.amount.value) }
        #expect(LumenSpectrumShares.threads(weights) == [13, 5, 3, 2, 1])
    }
}
