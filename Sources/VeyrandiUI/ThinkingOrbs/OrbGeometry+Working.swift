import Darwin

/// Static paths and distinct signed speeds make each orbit an independent moving layer.
private struct OrbOrbit {
    let radius: Double
    let yaw: Double
    let tilt: Double
    let speed: Double
    let phase: Double
    let path: [OrbPoint]

    init(index: Int, orbitCount: Int, samples: Int, pace: Double) {
        let radius = 0.42 + 0.54 * Double((index * 5) % orbitCount) / Double(orbitCount - 1)
        let yaw = Double(index) * 2.17
        let tilt = 0.24 + Double(index % 4) * 0.63
        self.radius = radius
        self.yaw = yaw
        self.tilt = tilt
        speed = pace * (0.65 + Double(index) * 0.17) * (index.isMultiple(of: 2) ? 1 : -1)
        phase = Double(index) * 0.71
        path = (0..<samples).map { sample in
            let angle = Double(sample) * 2 * .pi / Double(samples)
            return OrbPoint(horizontal: radius * Darwin.cos(angle), vertical: radius * Darwin.sin(angle), depth: 0)
                .rotated(yaw: yaw, tilt: tilt)
        }
    }

    func particle(angle: Double) -> OrbPoint {
        OrbPoint(horizontal: radius * Darwin.cos(angle), vertical: radius * Darwin.sin(angle), depth: 0)
            .rotated(yaw: yaw, tilt: tilt)
    }
}

extension OrbGeometry {
    private static let inlineOrbits = (0..<4).map { OrbOrbit(index: $0, orbitCount: 4, samples: 8, pace: 2.2) }
    private static let regularOrbits = (0..<9).map { OrbOrbit(index: $0, orbitCount: 9, samples: 20, pace: 1.0) }

    static func working(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let orbits = size == .inline ? inlineOrbits : regularOrbits
        let assemblyYaw = time * (size == .inline ? 0.44 : 0.23)
        let particleCount = size == .inline ? 2 : 3
        var dots: [OrbDot] = []
        for orbit in orbits {
            for sample in orbit.path {
                let point = sample.rotated(yaw: assemblyYaw, tilt: 0.28)
                let depth = (point.depth + 1) / 2
                dots.append(
                    OrbDot(
                        point: point, radius: (size == .inline ? 0.24 : 0.3) * (0.7 + depth * 0.3),
                        opacity: 0.28 + depth * 0.3, visibility: 0.32))
            }
            for particle in 0..<particleCount {
                let angle = orbit.phase + time * orbit.speed + Double(particle) * 2 * .pi / Double(particleCount)
                let point = orbit.particle(angle: angle).rotated(yaw: assemblyYaw, tilt: 0.28)
                let depth = (point.depth + 1) / 2
                dots.append(
                    OrbDot(
                        point: point, radius: (size == .inline ? 0.74 : 1.1) * (0.45 + depth * 0.55),
                        opacity: 0.35 + depth * 0.62))
            }
        }
        return sorted(dots)
    }
}
