import CoreGraphics
import Testing

@testable import VeyrandiPresentation

@Suite("Lumen cloth math")
struct LumenClothTests {
    private let cloth = LumenCloth(
        days: 4, bands: [[60, 0, 20], [0, 10, 10]], earlier: [0, 100, 0, 100],
        earlierBands: [[0, 100, 0, 0], [0, 0, 0, 100]])
    private let last = LumenCloth.steps.upperBound

    private func same(_ left: Double, _ right: Double) -> Bool { abs(left - right) < 1e-9 }

    @Test("The end of each band is its share of the largest total")
    func heights() {
        let pose = cloth.pose()
        #expect(cloth.covered == 3)
        #expect(same(pose.now, 0.75))
        #expect(same(pose.height(0, last), 0.4))
        #expect(same(pose.height(1, last), 0.1))
        #expect(same(pose.base(1, last), 0.4))
        #expect(same(pose.lead(last), 0.5))
        #expect(same(pose.earlier(last), 1))
    }

    @Test("A focused category moves to the base with its own earlier line")
    func focus() {
        let pose = cloth.pose(focus: 1)
        #expect(pose.base(1, last) == 0)
        #expect(same(pose.base(0, last), 0.1))
        #expect(same(pose.lead(last), 0.1))
        #expect(same(pose.earlier(last), 0.5))
        #expect(same(pose.height(0, last), cloth.pose().height(0, last)))
        #expect(cloth.pose(focus: 7) == cloth.pose())
    }

    @Test("A place maps to a recorded day and not to a later one")
    func days() {
        #expect(cloth.day(at: 0) == 0)
        #expect(cloth.day(at: 0.3) == 1)
        #expect(cloth.day(at: 1) == 2)
        #expect(cloth.day(at: -1) == 0)
        #expect(same(cloth.end(of: 1), 0.5))
        #expect(LumenCloth(days: 4, bands: []).day(at: 0.5) == nil)
    }

    @Test("A touch finds the band under it and an empty area finds none")
    func touch() {
        let pose = cloth.pose()
        let size = CGSize(width: 400, height: 200)
        #expect(pose.band(at: CGPoint(x: 299, y: 190), in: size, count: 2) == 0)
        #expect(pose.band(at: CGPoint(x: 299, y: 110), in: size, count: 2) == 1)
        #expect(pose.band(at: CGPoint(x: 299, y: 20), in: size, count: 2) == nil)
    }

    @Test("The marks at the band ends keep their order and do not meet")
    func centers() {
        let thin = LumenCloth(days: 1, bands: [[90], [4], [3], [2], [1]])
        let centers = thin.pose().centers(count: 5, height: 176, spacing: 19)
        for (upper, lower) in zip(centers.dropFirst(), centers) { #expect(lower - upper >= 19 - 1e-9) }
        #expect(centers.allSatisfy { $0 >= 9.5 - 1e-9 && $0 <= 166.5 + 1e-9 })
    }

    @Test("A mark stays at the middle of its band, and crowded marks spread around the middle of their bands")
    func alignment() {
        let crowded = LumenCloth(days: 1, bands: [[40], [5], [5], [5], [45]])
        let centers = crowded.pose().centers(count: 5, height: 200, spacing: 19)
        for (center, expected) in zip(centers, [160.0, 124, 105, 86, 45]) { #expect(abs(center - expected) < 1e-6) }
    }

    @Test("No spending gives a flat pose with finite values")
    func empty() {
        let pose = LumenCloth(days: 30, bands: [[0, 0]]).pose()
        #expect(pose.vector.values.allSatisfy { $0.isFinite })
        #expect(pose.lead(last) == 0)
        #expect(pose.levels(0, height: 176).isEmpty)
    }
}
