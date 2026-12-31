import Testing

@testable import VeyrandiPresentation

@Suite("Lumen cloth math")
struct LumenClothTests {
    private let cloth = LumenCloth(
        bands: [[60, 0, 20], [0, 10, 10]], earlier: [0, 125, 0, 100],
        earlierBands: [[0, 125, 0, 0], [0, 0, 0, 100]])
    private let last = LumenCloth.steps.upperBound

    private func same(_ left: Double, _ right: Double) -> Bool { abs(left - right) < 1e-9 }

    @Test("The end of each band is its share of the largest total")
    func heights() {
        let pose = cloth.pose()
        #expect(cloth.start == 0 && cloth.days == 3)
        #expect(same(pose.height(0, last), 0.64))
        #expect(same(pose.height(1, last), 0.16))
        #expect(same(pose.base(1, last), 0.64))
        #expect(same(pose.lead(last), 0.8))
        #expect(same(pose.earlier(last), 1))
    }

    @Test("A focused category moves to the base and fills the plot, with its own earlier line")
    func focus() {
        let first = cloth.pose(focus: 0)
        #expect(same(first.lead(last), 0.64) && same(first.earlier(last), 1))
        let second = cloth.pose(focus: 1)
        #expect(second.base(1, last) == 0)
        #expect(same(second.lead(last), 1) && same(second.base(0, last), 1))
        #expect(second.earlier(last) == 0)
        #expect(cloth.pose(focus: 7) == cloth.pose())
    }

    @Test("A selection lowers its band in one direction and does not empty the plot")
    func path() {
        let small = LumenCloth(bands: [[40], [50], [10]])
        func bases(from old: Int?, to new: Int) -> [Double] {
            let (start, end) = (small.pose(focus: old), small.pose(focus: new))
            return [0, 0.25, 0.5, 0.75, 1].map { part in
                var pose = start
                var step = end.vector - start.vector
                step.scale(by: part)
                pose.vector = start.vector + step
                return pose.base(new, last)
            }
        }
        for (found, expected) in zip(bases(from: nil, to: 1), [0.4, 0.3, 0.2, 0.1, 0]) {
            #expect(same(found, expected))
        }
        for (found, expected) in zip(bases(from: 1, to: 2), [1.4, 1.05, 0.7, 0.35, 0]) {
            #expect(same(found, expected))
        }
    }

    @Test("A long time before the first record is not in the plot, and a short one stays")
    func start() {
        let bands = [[0, 0, 0, 0, 0, 0, 5, 0, 5, 10.0]]
        let late = LumenCloth(bands: bands)
        #expect(late.start == 6 && late.days == 4)
        #expect(late.day(at: 0) == 6 && late.day(at: 1) == 9)
        #expect(same(late.end(of: 6), 0.25) && same(late.end(of: 9), 1))
        #expect(same(late.pose().lead(last), 1))
        #expect(LumenCloth(bands: bands + [[0, 0, 0, 0, 0, 0, 0, 0, 0, 1]]).pose(focus: 1).lead(last) == 1)
        #expect(LumenCloth(bands: bands, earlier: [0, 0, 3]).start == 0)
    }

    @Test("The top line is the total also while a refund is larger than the spending of its category")
    func refund() {
        let pose = LumenCloth(bands: [[100, 0, 0], [0, -60, 200]]).pose()
        #expect(same(pose.lead(last * 2 / 3), 40.0 / 240))
        #expect(same(pose.height(1, last * 2 / 3), 0) && same(pose.lead(last), 1))
    }

    @Test("The other bands stay in contact above the plot of a small category and do not grow")
    func others() {
        let pose = LumenCloth(bands: [[60_000], [1], [39_999]]).pose(focus: 1)
        #expect(same(pose.height(1, last), 1) && same(pose.height(0, last), 0.6))
        #expect(same(pose.base(0, last), 1) && same(pose.base(2, last), 1.6))
    }

    @Test("A place maps to a recorded day and not to a later one")
    func days() {
        #expect(cloth.day(at: 0) == 0)
        #expect(cloth.day(at: 0.4) == 1)
        #expect(cloth.day(at: 1) == 2)
        #expect(cloth.day(at: -1) == 0)
        #expect(same(cloth.end(of: 1), 2.0 / 3))
        #expect(LumenCloth(bands: []).day(at: 0.5) == nil)
    }

    @Test("A touch finds the band under it and an empty area finds none")
    func touch() {
        let pose = cloth.pose()
        #expect(pose.band(at: 0.9975, level: 190, height: 200, count: 2) == 0)
        #expect(pose.band(at: 0.9975, level: 50, height: 200, count: 2) == 1)
        #expect(pose.band(at: 0.15, level: 20, height: 200, count: 2) == nil)
        let chosen = cloth.pose(focus: 1)
        #expect(chosen.band(at: 0.9975, level: 20, height: 200, count: 2) == 1)
        #expect(chosen.band(at: 0.15, level: 190, height: 200, count: 2) == nil)
    }

    @Test("The marks at the band ends keep their order and do not meet")
    func centers() {
        let thin = LumenCloth(bands: [[90], [4], [3], [2], [1]])
        let centers = thin.pose().centers(count: 5, height: 176, spacing: 19)
        for (upper, lower) in zip(centers.dropFirst(), centers) { #expect(lower - upper >= 19 - 1e-9) }
        #expect(centers.allSatisfy { $0 >= 9.5 - 1e-9 && $0 <= 166.5 + 1e-9 })
    }

    @Test("A mark stays at the middle of its band, and crowded marks spread around the middle of their bands")
    func alignment() {
        let crowded = LumenCloth(bands: [[40], [5], [5], [5], [45]])
        let centers = crowded.pose().centers(count: 5, height: 200, spacing: 19)
        for (center, expected) in zip(centers, [160.0, 124, 105, 86, 45]) { #expect(abs(center - expected) < 1e-6) }
    }

    @Test("No spending gives a flat pose with finite values")
    func empty() {
        let pose = LumenCloth(bands: [[0, 0]]).pose()
        #expect(pose.vector.values.allSatisfy { $0.isFinite })
        #expect(pose.lead(last) == 0)
        #expect(pose.levels(0, height: 176).isEmpty)
    }

    @Test("The cloth keeps at most five bands and knows when it has an earlier line")
    func bandsAndEarlier() {
        let many = LumenCloth(bands: (1...7).map { [Double($0)] })
        #expect(many.count == LumenCloth.slots)
        #expect(!many.hasEarlier)
        #expect(cloth.count == 2 && cloth.hasEarlier)
    }

    @Test("Only a focused band glows, and only when the others are dark")
    func glow() {
        let whole = cloth.pose()
        #expect((0..<LumenCloth.slots).allSatisfy { whole.glow($0) == 0 })
        let focused = cloth.pose(focus: 1)
        #expect(same(focused.glow(1), 1))
        #expect(focused.glow(0) == 0)
    }

    @Test("A band holds evenly spaced levels across its height")
    func levels() throws {
        let levels = cloth.pose().levels(0, height: 100)
        #expect(levels.count == 12)
        #expect(same(try #require(levels.first), 0.045))
        #expect(same(try #require(levels.last), 0.595))
        #expect(zip(levels, levels.dropFirst()).allSatisfy { same($1 - $0, LumenCloth.pitch / 100) })
        #expect(LumenCloth(bands: [[0, 0]]).pose().levels(0, height: 100).isEmpty)
    }
}
