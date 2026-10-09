import Testing
@testable import VeyrandiUI

@Suite("Sphere choreography")
struct OrbSphereChoreographyTests {
    @Test("Searching has a front-facing size ridge instead of brightness alone", arguments: ThinkingOrbSize.allCases)
    func searchRidge(size: ThinkingOrbSize) {
        let frames = (0...48).map { OrbGeometry.frame(state: .searching, size: size, time: Double($0) / 20) }
        let dots = frames.flatMap(\.dots)
        let large = size == .inline ? 0.66 : 0.9
        #expect(dots.contains { $0.radius > large })
        #expect(dots.filter { $0.point.depth < 0 }.allSatisfy { $0.radius < large })
        #expect(frames[0].dots.count < (size == .inline ? 48 : 192))
        #expect(frames[0] != frames[1])
    }

    @Test(
        "Searching sweeps the front several times while the globe makes a slower turn",
        arguments: ThinkingOrbSize.allCases)
    func searchTempo(size: ThinkingOrbSize) {
        let large = size == .inline ? 0.66 : 0.9
        let ridge = (0...125).map { tick in
            OrbGeometry.frame(state: .searching, size: size, time: Double(tick) / 50).dots.contains {
                $0.radius > large
            }
        }
        let arrivals = zip(ridge, ridge.dropFirst()).filter { !$0 && $1 }.count
        #expect(arrivals >= 2)
    }

    @Test("Solving holds each turn and reverses to a resting solved arrangement", arguments: ThinkingOrbSize.allCases)
    func solveSequence(size: ThinkingOrbSize) {
        let slot = size == .inline ? 0.9 : 0.72
        let original = distances(OrbGeometry.frame(state: .solving, size: size, time: 0))
        let firstHold = distances(OrbGeometry.frame(state: .solving, size: size, time: slot * 0.82))
        let laterHold = distances(OrbGeometry.frame(state: .solving, size: size, time: slot * 0.97))
        let scrambled = distances(OrbGeometry.frame(state: .solving, size: size, time: slot * 2.8))
        let rest = distances(OrbGeometry.frame(state: .solving, size: size, time: slot * 6 + 0.3))
        let laterRest = distances(OrbGeometry.frame(state: .solving, size: size, time: slot * 6 + 0.7))
        #expect(difference(firstHold, laterHold) < 0.000_001)
        #expect(difference(original, scrambled) > 0.02)
        #expect(difference(original, rest) < 0.000_001)
        #expect(difference(rest, laterRest) < 0.000_001)
    }

    @Test("Listening expands whole latitude rings with different radial waves", arguments: ThinkingOrbSize.allCases)
    func listeningRings(size: ThinkingOrbSize) {
        let first = OrbGeometry.frame(state: .listening, size: size, time: 0.6)
        let later = OrbGeometry.frame(state: .listening, size: size, time: 0.9)
        let squaredRadii = first.dots.map { squaredLength($0.point) }
        let rings = Set(squaredRadii.map { Int(($0 * 10_000).rounded()) })
        #expect(rings.count <= (size == .inline ? 4 : 8))
        #expect(squaredRadii.contains { $0 > 1.02 })
        #expect(squaredRadii.contains { $0 < 0.98 })
        #expect(difference(distances(first), distances(later)) > 0.05)
    }

    @Test(
        "Connecting changes its network and sends fading packets over the surface", arguments: ThinkingOrbSize.allCases)
    func network(size: ThinkingOrbSize) {
        let times = [0.0, 0.3, 0.8, 1.7, 2.9, 4.7, 6.3]
        let frames = times.map { OrbGeometry.frame(state: .connecting, size: size, time: $0) }
        #expect(Set(frames.map { $0.lines.count }).count > 1)
        #expect(frames.flatMap(\.dots).allSatisfy { abs(squaredLength($0.point) - 1) < 0.000_001 })
        #expect(frames.flatMap(\.dots).contains { $0.visibility < 0.1 })
        #expect(frames.flatMap(\.lines).contains { $0.visibility < 0.2 })
        #expect(frames.allSatisfy { !$0.lines.isEmpty && $0.lines.count <= 64 })
    }

    @Test("Latitude sampling avoids small crowded polar gaps", arguments: ThinkingOrbSize.allCases)
    func poleSpacing(size: ThinkingOrbSize) throws {
        let points = OrbGeometry.frame(state: .searching, size: size, time: 0).dots.map(\.point)
        let gaps = points.enumerated().map { index, point in
            points.enumerated().filter { $0.offset != index }.map { other in
                squaredDistance(point, other.element)
            }.min() ?? 0
        }
        let narrowest = try #require(gaps.min())
        let widest = try #require(gaps.max())
        #expect(narrowest / widest > 0.5)
    }

    @Test("Network endpoint changes are invisible at the switch", arguments: ThinkingOrbSize.allCases)
    func packetContinuity(size: ThinkingOrbSize) {
        let duration = size == .inline ? 3.1 : 2.4
        for packet in 0..<(size == .inline ? 2 : 5) {
            let boundary = duration * (2 - Double(packet) * 0.23)
            let before = inkMoment(OrbGeometry.frame(state: .connecting, size: size, time: boundary - 0.0001))
            let after = inkMoment(OrbGeometry.frame(state: .connecting, size: size, time: boundary + 0.0001))
            #expect(squaredDistance(before, after) < 0.000_01)
        }
    }

    @Test("Sphere animation remains bounded throughout many sequence changes", arguments: ThinkingOrbSize.allCases)
    func sequenceBounds(size: ThinkingOrbSize) {
        for state in [ThinkingOrbState.searching, .solving, .listening, .connecting] {
            for tick in 0...160 {
                let frame = OrbGeometry.frame(state: state, size: size, time: Double(tick) * 0.37)
                #expect(frame.dots.count <= 256 && frame.lines.count < 64)
                for mark in frame.dots {
                    #expect(mark.radius > 0 && mark.radius <= 1.2)
                    #expect(mark.opacity > 0 && mark.opacity <= 1)
                    #expect(mark.visibility >= 0 && mark.visibility <= 1)
                    #expect(squaredLength(mark.point).isFinite && squaredLength(mark.point) <= 1.44)
                }
            }
        }
    }

    private func inkMoment(_ frame: OrbFrame) -> OrbPoint {
        frame.dots.reduce(OrbPoint(horizontal: 0, vertical: 0, depth: 0)) { result, dot in
            let weight = dot.visibility * dot.opacity * dot.radius * dot.radius
            return OrbPoint(
                horizontal: result.horizontal + dot.point.horizontal * weight,
                vertical: result.vertical + dot.point.vertical * weight, depth: result.depth + dot.point.depth * weight)
        }
    }

    private func squaredLength(_ point: OrbPoint) -> Double {
        point.horizontal * point.horizontal + point.vertical * point.vertical + point.depth * point.depth
    }

    private func squaredDistance(_ first: OrbPoint, _ second: OrbPoint) -> Double {
        let horizontal = first.horizontal - second.horizontal
        let vertical = first.vertical - second.vertical
        let depth = first.depth - second.depth
        return horizontal * horizontal + vertical * vertical + depth * depth
    }

    private func distances(_ frame: OrbFrame) -> [Double] {
        frame.dots.enumerated().flatMap { index, dot in
            frame.dots.dropFirst(index + 1).map { other in
                let horizontal = dot.point.horizontal - other.point.horizontal
                let vertical = dot.point.vertical - other.point.vertical
                let depth = dot.point.depth - other.point.depth
                return horizontal * horizontal + vertical * vertical + depth * depth
            }
        }.sorted()
    }

    private func difference(_ first: [Double], _ second: [Double]) -> Double {
        zip(first, second).map { abs($0 - $1) }.max() ?? 0
    }
}
