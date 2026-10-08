import Darwin

/// Static samples support the volume without competing with the active strands.
enum OrbCurveSamples {
    static let inlineGhost = sphere(count: 18)
    static let regularGhost = sphere(count: 48)
    static let inlineBand = (0..<14).map { Double($0) * 2 * .pi / 14 }
    static let regularBand = (0..<32).map { Double($0) * 2 * .pi / 32 }

    static func ghost(size: ThinkingOrbSize, yaw: Double, tilt: Double) -> [OrbDot] {
        let samples = size == .inline ? inlineGhost : regularGhost
        return samples.map { sample in
            let point = sample.rotated(yaw: yaw, tilt: tilt)
            return OrbDot(
                point: point, radius: size == .inline ? 0.25 : 0.38,
                opacity: 0.08 + (point.depth + 1) * 0.04, visibility: 0.65)
        }
    }

    private static func sphere(count: Int) -> [OrbPoint] {
        (0..<count).map { index in
            let height = 1 - (Double(index) + 0.5) * 2 / Double(count)
            let radius = Darwin.sqrt(1 - height * height)
            let angle = Double(index) * .pi * (3 - Darwin.sqrt(5))
            return OrbPoint(horizontal: radius * Darwin.cos(angle), vertical: height, depth: radius * Darwin.sin(angle))
        }
    }
}
