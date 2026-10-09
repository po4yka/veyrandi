import Darwin
import Testing
@testable import VeyrandiUI

@Suite("Orb curve choreography")
struct OrbCurveChoreographyTests {
    @Test("Weaving travels between both poles over a faint sphere", arguments: ThinkingOrbSize.allCases)
    func poleBraid(size: ThinkingOrbSize) {
        let first = OrbGeometry.frame(state: .weaving, size: size, time: 0)
        let later = OrbGeometry.frame(state: .weaving, size: size, time: 0.3)
        #expect(first.dots.contains { $0.opacity < 0.2 })
        #expect(first.dots.contains { $0.point.vertical < -0.8 })
        #expect(first.dots.contains { $0.point.vertical > 0.8 })
        // A spherical helix stays on, or just above/below, the sphere at every latitude.
        #expect(first.dots.allSatisfy { length($0.point) > 0.9 && length($0.point) < 1.1 })
        #expect(first != later)
        #expect(later.dots.contains { length($0.point) > 1.02 })
        #expect(later.dots.contains { length($0.point) < 0.98 })
    }

    @Test("Composing is a spherical band with fixed ghost orientation", arguments: ThinkingOrbSize.allCases)
    func sphericalRibbon(size: ThinkingOrbSize) {
        let first = OrbGeometry.frame(state: .composing, size: size, time: 0)
        let later = OrbGeometry.frame(state: .composing, size: size, time: 0.4)
        let firstGhost = first.dots.filter { $0.opacity < 0.2 }
        #expect(!firstGhost.isEmpty)
        #expect(firstGhost == later.dots.filter { $0.opacity < 0.2 })
        #expect(first.dots.allSatisfy { abs(length($0.point) - 1) < 0.000_001 })
        #expect(later.dots.allSatisfy { abs(length($0.point) - 1) < 0.000_001 })
        #expect(Set(first.dots.filter { $0.opacity >= 0.2 }.map(\.visibility)).count >= 2)
        #expect(first != later)
    }

    @Test("Breathing has two radial waves and open planar dot spacing", arguments: ThinkingOrbSize.allCases)
    func breathingBand(size: ThinkingOrbSize) {
        for time in [0.0, 0.2, 0.5, 1.1] {
            let frame = OrbGeometry.frame(state: .breathing, size: size, time: time)
            #expect(frame.dots.allSatisfy { $0.point.depth == 0 })
            #expect(radialAmplitude(frame, frequency: 3) > 0.04)
            #expect(radialAmplitude(frame, frequency: 5) > 0.02)
            assertOpenSpacing(frame, size: size)
        }
    }

    @Test("Shaping holds aligned shapes and retains open spacing through morphs", arguments: ThinkingOrbSize.allCases)
    func heldShapes(size: ThinkingOrbSize) {
        let stage = size == .inline ? 1.1 : 1.0
        for shape in 0..<3 {
            let first = OrbGeometry.frame(state: .shaping, size: size, time: (Double(shape) + 0.1) * stage)
            let later = OrbGeometry.frame(state: .shaping, size: size, time: (Double(shape) + 0.4) * stage)
            let firstScale = length(first.dots[0].point)
            let laterScale = length(later.dots[0].point)
            #expect(abs(first.dots[0].point.horizontal) < 0.000_001)
            #expect(first.dots[0].point.vertical < 0)
            for (initial, held) in zip(first.dots, later.dots) {
                #expect(abs(initial.point.horizontal / firstScale - held.point.horizontal / laterScale) < 0.000_001)
                #expect(abs(initial.point.vertical / firstScale - held.point.vertical / laterScale) < 0.000_001)
            }
            if shape == 2 {
                let edge = abs(first.dots[0].point.vertical)
                #expect(
                    first.dots.allSatisfy {
                        abs(abs($0.point.horizontal) - edge) < 0.003 || abs(abs($0.point.vertical) - edge) < 0.003
                    })
            }
        }
        for index in 0..<60 {
            let time = Double(index) * stage / 20
            assertOpenSpacing(OrbGeometry.frame(state: .shaping, size: size, time: time), size: size)
        }
    }

    @Test("Blended shape outlines retain even arc spacing", arguments: ThinkingOrbSize.allCases)
    func morphSpacing(size: ThinkingOrbSize) {
        let stage = size == .inline ? 1.1 : 1.0
        for time in [0.8, 1.8, 2.8] {
            let dots = OrbGeometry.frame(state: .shaping, size: size, time: time * stage).dots
            let chords = dots.indices.map { index in
                let next = dots[(index + 1) % dots.count]
                return Darwin.hypot(
                    dots[index].point.horizontal - next.point.horizontal,
                    dots[index].point.vertical - next.point.vertical)
            }
            // A chord that crosses a corner is shorter than its arc, especially with the sparse inline profile.
            #expect((chords.max() ?? 1) / (chords.min() ?? 1) < (size == .inline ? 1.15 : 1.08))
        }
    }

    @Test("Curve wraps have no visible jump", arguments: ThinkingOrbSize.allCases)
    func continuousPhases(size: ThinkingOrbSize) {
        let states: [ThinkingOrbState] = [.weaving, .composing, .breathing, .shaping]
        for state in states {
            for index in 1...240 {
                let time = Double(index) / 20
                let before = moments(OrbGeometry.frame(state: state, size: size, time: time - 0.000_01))
                let after = moments(OrbGeometry.frame(state: state, size: size, time: time + 0.000_01))
                #expect(zip(before, after).allSatisfy { abs($0 - $1) < 0.003 })
            }
        }
    }

    private func moments(_ frame: OrbFrame) -> [Double] {
        frame.dots.reduce(into: [0.0, 0, 0, 0]) { result, dot in
            let ink = dot.radius * dot.radius * dot.opacity * dot.visibility
            result[0] += dot.point.horizontal * ink
            result[1] += dot.point.vertical * ink
            result[2] += dot.point.depth * ink
            result[3] += ink
        }
    }

    private func radialAmplitude(_ frame: OrbFrame, frequency: Double) -> Double {
        var cosine = 0.0
        var sine = 0.0
        for dot in frame.dots {
            let angle = Darwin.atan2(dot.point.vertical, dot.point.horizontal)
            cosine += length(dot.point) * Darwin.cos(angle * frequency)
            sine += length(dot.point) * Darwin.sin(angle * frequency)
        }
        return 2 * Darwin.hypot(cosine, sine) / Double(frame.dots.count)
    }

    private func assertOpenSpacing(_ frame: OrbFrame, size: ThinkingOrbSize) {
        let scale = size.points * 0.38
        for (index, dot) in frame.dots.enumerated() {
            for other in frame.dots.prefix(index) {
                let distance =
                    Darwin.hypot(
                        dot.point.horizontal - other.point.horizontal, dot.point.vertical - other.point.vertical)
                    * scale
                #expect(distance > dot.radius + other.radius + 0.08)
            }
        }
    }

    private func length(_ point: OrbPoint) -> Double {
        Darwin.sqrt(point.horizontal * point.horizontal + point.vertical * point.vertical + point.depth * point.depth)
    }
}
