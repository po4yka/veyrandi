import Darwin

extension OrbGeometry {
    static let inlineAngles = angles(count: 36)
    static let regularAngles = angles(count: 96)

    static func angles(count: Int) -> [Double] {
        (0..<count).map { Double($0) / Double(count) * 2 * .pi }
    }

    static func weaving(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let angles = size == .inline ? inlineAngles : regularAngles
        // Sample every other point: the three strands retain open space at 20 pt.
        let dots = (0..<3).flatMap { strand in
            stride(from: 0, to: angles.count, by: 2).map { index in
                let angle = angles[index]
                let phase = angle * 2 + Double(strand) * 2 * .pi / 3 + time * 0.7
                let radius = 0.75 + 0.18 * Darwin.cos(phase)
                let point = OrbPoint(
                    horizontal: radius * Darwin.cos(angle), vertical: radius * Darwin.sin(angle),
                    depth: 0.4 * Darwin.sin(phase))
                return dot(point.rotated(yaw: 0.5, tilt: 0.6), size: size)
            }
        }
        return sorted(dots)
    }

    static func composing(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let angles = size == .inline ? inlineAngles : regularAngles
        let dots = [-1.0, 1.0].flatMap { edge in
            angles.map { angle in
                let point = OrbPoint(
                    horizontal: Darwin.cos(angle), vertical: Darwin.sin(angle * 2 + time) * 0.28 + edge * 0.12,
                    depth: Darwin.sin(angle))
                return dot(point.rotated(yaw: time * 0.15, tilt: 0.4), size: size)
            }
        }
        return sorted(dots)
    }

    static func breathing(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let angles = size == .inline ? inlineAngles : regularAngles
        return sorted(
            angles.map { angle in
                let radius = 0.78 + 0.1 * Darwin.sin(time * 1.2) + 0.045 * Darwin.sin(angle * 3 + time * 0.6)
                let point = OrbPoint(
                    horizontal: radius * Darwin.cos(angle), vertical: radius * Darwin.sin(angle),
                    depth: Darwin.sin(angle) * 0.2)
                return dot(point, size: size)
            })
    }

    static func shaping(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let angles = size == .inline ? inlineAngles : regularAngles
        let cycle = time.truncatingRemainder(dividingBy: 9) / 3
        let shape = Int(cycle)
        let fraction = cycle - Darwin.floor(cycle)
        let amount = fraction * fraction * (3 - 2 * fraction)
        return sorted(
            angles.map { angle in
                let point = interpolate(
                    outline(shape: shape, fraction: angle / (2 * .pi)),
                    outline(shape: (shape + 1) % 3, fraction: angle / (2 * .pi)), amount: amount)
                return dot(point, size: size)
            })
    }

    static func outline(shape: Int, fraction: Double) -> OrbPoint {
        if shape == 0 {
            let angle = fraction * 2 * .pi - .pi / 2
            return OrbPoint(horizontal: Darwin.cos(angle), vertical: Darwin.sin(angle), depth: 0)
        }
        let sides = shape == 1 ? 3 : 4
        let position = fraction * Double(sides)
        let edge = Darwin.floor(position)
        let angle = edge / Double(sides) * 2 * .pi - .pi / 2
        let next = angle + 2 * .pi / Double(sides)
        return interpolate(
            OrbPoint(horizontal: Darwin.cos(angle), vertical: Darwin.sin(angle), depth: 0),
            OrbPoint(horizontal: Darwin.cos(next), vertical: Darwin.sin(next), depth: 0), amount: position - edge)
    }
}
