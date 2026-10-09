import Testing
@testable import VeyrandiUI

@Suite("Working orb geometry")
struct OrbWorkingTests {
    @Test(
        "Working has varied orbit radii, faint paths, active particles, and no sample-step repetition",
        arguments: ThinkingOrbSize.allCases)
    func orbitalChoreography(size: ThinkingOrbSize) throws {
        let first = OrbGeometry.frame(state: .working, size: size, time: 0.6)
        let radii = first.dots.map { dot in
            let point = dot.point
            return (point.horizontal * point.horizontal + point.vertical * point.vertical + point.depth * point.depth)
                .squareRoot()
        }
        #expect(try #require(radii.min()) < 0.55)
        #expect(try #require(radii.max()) > 0.85)
        let paths = first.dots.filter { $0.visibility < 0.5 }
        let particles = first.dots.filter { $0.visibility == 1 }
        #expect(paths.count > particles.count && !particles.isEmpty)
        if let largestPath = paths.map(\.radius).max(), let largestParticle = particles.map(\.radius).max() {
            #expect(largestParticle > largestPath * 1.5)
        }
        // The old equal-speed, uniform rings repeat exactly at these sample intervals.
        let sampleInterval = size == .inline ? 0.5279987653092089 : 0.18479956785822313
        let next = OrbGeometry.frame(state: .working, size: size, time: 0.6 + sampleInterval)
        let movement =
            first.dots.map { firstDot in
                next.dots.map { nextDot in distance(firstDot.point, nextDot.point) }.min() ?? 0
            }.reduce(0, +) / Double(first.dots.count)
        #expect(movement > 0.002)
    }

    private func distance(_ first: OrbPoint, _ second: OrbPoint) -> Double {
        let horizontal = first.horizontal - second.horizontal
        let vertical = first.vertical - second.vertical
        let depth = first.depth - second.depth
        return (horizontal * horizontal + vertical * vertical + depth * depth).squareRoot()
    }

    @Test("Working changes with time and uses a smaller inline profile")
    func working() {
        let regular = OrbGeometry.frame(state: .working, size: .regular, time: 0)
        let inline = OrbGeometry.frame(state: .working, size: .inline, time: 0)
        #expect(regular.dots.count > inline.dots.count)
        #expect(regular != OrbGeometry.frame(state: .working, size: .regular, time: 1))
        #expect(regular == OrbGeometry.frame(state: .working, size: .regular, time: 0))
    }
}
