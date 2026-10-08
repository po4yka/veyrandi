import Darwin

extension OrbGeometry {
    static func weaving(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let count = size == .inline ? 14 : 40
        let drift = time * (size == .inline ? 0.11 : 0.075)
        let yaw = time * (size == .inline ? 0.95 : 0.64)
        var dots = OrbCurveSamples.ghost(size: size, yaw: yaw, tilt: 0.25)
        for strand in 0..<3 {
            let offset = Double(strand) * 2 * .pi / 3
            for index in 0..<count {
                let progress = (Double(index) + 0.5) / Double(count) + drift
                let height = (progress - Darwin.floor(progress)) * 2 - 1
                let longitude = height * 2.7 * .pi + offset
                let crossing = 1 + 0.065 * Darwin.sin(height * 5.4 * .pi + offset * 2 + time * 1.3)
                let ring = Darwin.sqrt(max(0, 1 - height * height))
                let point = OrbPoint(
                    horizontal: ring * Darwin.cos(longitude) * crossing, vertical: height * crossing,
                    depth: ring * Darwin.sin(longitude) * crossing
                ).rotated(yaw: yaw, tilt: 0.25)
                let fade = min(1, max(0, (1 - abs(height)) / 0.22))
                let depth = min(1, max(0, (point.depth + 1) / 2))
                dots.append(
                    OrbDot(
                        point: point, radius: (size == .inline ? 0.52 : 1.0) * (0.5 + depth * 0.5),
                        opacity: 0.35 + depth * 0.6, visibility: fade * fade))
            }
        }
        return sorted(dots)
    }

}
