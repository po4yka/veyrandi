import Darwin

extension OrbGeometry {
    static func composing(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let lanes = size == .inline ? 3 : 5
        let angles = size == .inline ? OrbCurveSamples.inlineBand : OrbCurveSamples.regularBand
        let clock = time * (size == .inline ? 1.28 : 1)
        var dots = OrbCurveSamples.ghost(size: size, yaw: 0, tilt: 0.76)
        for lane in 0..<lanes {
            let centeredLane = Double(lane) - Double(lanes - 1) / 2
            let edge = abs(centeredLane) / (Double(lanes - 1) / 2)
            for angle in angles {
                let wave =
                    0.18 * Darwin.sin(angle * 3 - clock * 3.9 + centeredLane * 0.18)
                    + 0.085 * Darwin.sin(angle * 5 + clock * 2.7)
                let offset = centeredLane * (size == .inline ? 0.22 : 0.14) + wave
                let divisor = Darwin.sqrt(1 + offset * offset)
                let point = OrbPoint(
                    horizontal: Darwin.cos(angle) / divisor, vertical: Darwin.sin(angle) / divisor,
                    depth: offset / divisor
                ).rotated(yaw: 0, tilt: 0.76)
                let depth = (point.depth + 1) / 2
                dots.append(
                    OrbDot(
                        point: point,
                        radius: (size == .inline ? 0.44 : 0.9) * (0.5 + depth * 0.5) * (1 - edge * 0.2),
                        opacity: 0.32 + depth * 0.63, visibility: 1 - edge * 0.35))
            }
        }
        return sorted(dots)
    }

    static func breathing(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let lanes = size == .inline ? 2 : 3
        let angles = size == .inline ? OrbCurveSamples.inlineBand : OrbCurveSamples.regularBand
        let clock = time * (size == .inline ? 1.16 : 1)
        var dots: [OrbDot] = []
        for lane in 0..<lanes {
            let centeredLane = Double(lane) - Double(lanes - 1) / 2
            // Half-step staggering retains a visible gap between neighboring lanes.
            let stagger = Double(lane % 2) * .pi / Double(angles.count)
            for sample in angles {
                let angle = sample + stagger
                let wave =
                    0.07 * Darwin.sin(angle * 3 - clock * 3.7)
                    + 0.035 * Darwin.sin(angle * 5 + clock * 2.1)
                let radius = 0.84 + centeredLane * 0.09 + wave
                dots.append(
                    OrbDot(
                        point: OrbPoint(
                            horizontal: radius * Darwin.cos(angle), vertical: radius * Darwin.sin(angle), depth: 0),
                        radius: size == .inline ? 0.3 : 0.58,
                        opacity: 0.9, visibility: 1 - abs(centeredLane) * 0.2))
            }
        }
        return sorted(dots)
    }
}
