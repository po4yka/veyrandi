import Darwin

extension OrbGeometry {
    private static let inlineNetwork = networkSeeds(count: 10)
    private static let regularNetwork = networkSeeds(count: 20)

    private static func networkSeeds(count: Int) -> [OrbPoint] {
        (0..<count).map { index in
            let height = -1 + 2 * (Double(index) + 0.5) / Double(count)
            let radius = Darwin.sqrt(1 - height * height)
            let longitude = Double(index) * .pi * (3 - Darwin.sqrt(5))
            return OrbPoint(
                horizontal: radius * Darwin.cos(longitude), vertical: height, depth: radius * Darwin.sin(longitude))
        }
    }

    static func connecting(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let samples = size == .inline ? inlineNetwork : regularNetwork
        let nodes = samples.enumerated().map { index, sample in
            wanderingNode(sample, index: index, size: size, time: time)
        }
        var dots = nodes.enumerated().map { index, point in
            let pulse = (Darwin.sin(time * (size == .inline ? 2.1 : 2.7) + Double(index) * 1.7) + 1) / 2
            return sphereDot(point, size: size, emphasis: 0.82 + pulse * 0.35, scale: 0.9 + pulse * 0.5)
        }
        for packet in 0..<(size == .inline ? 2 : 5) {
            dots.append(networkPacket(nodes, index: packet, size: size, time: time))
        }
        return sorted(dots, lines: networkEdges(nodes, size: size))
    }

    private static func wanderingNode(
        _ sample: OrbPoint, index: Int, size: ThinkingOrbSize, time: Double
    ) -> OrbPoint {
        let seed = Double(index)
        let speed = 0.28 + Double(index % 5) * 0.043
        let localTime = time * (size == .inline ? 0.85 : 1)
        let longitude =
            Darwin.atan2(sample.depth, sample.horizontal)
            + 0.42 * Darwin.sin(localTime * speed + seed * 1.3)
        let height = min(0.98, max(-0.98, sample.vertical + 0.13 * Darwin.sin(localTime * speed * 1.4 + seed)))
        let radius = Darwin.sqrt(1 - height * height)
        let point = OrbPoint(
            horizontal: radius * Darwin.cos(longitude), vertical: height, depth: radius * Darwin.sin(longitude))
        return point.rotated(yaw: time * (size == .inline ? 0.30 : 0.38), tilt: 0.28)
    }

    private static func networkEdges(_ nodes: [OrbPoint], size: ThinkingOrbSize) -> [OrbLine] {
        let limit = size == .inline ? 1.22 : 0.96
        var lines: [OrbLine] = []
        for (index, start) in nodes.enumerated() {
            for end in nodes.dropFirst(index + 1) {
                let distance = Darwin.sqrt(
                    (start.horizontal - end.horizontal) * (start.horizontal - end.horizontal)
                        + (start.vertical - end.vertical) * (start.vertical - end.vertical)
                        + (start.depth - end.depth) * (start.depth - end.depth))
                guard distance < limit else { continue }
                let proximity = min(1, (limit - distance) / 0.35)
                let depth = (start.depth + end.depth + 2) / 4
                lines.append(
                    OrbLine(
                        start: start, end: end, opacity: (0.22 + depth * 0.42) * (0.7 + proximity * 0.3),
                        visibility: proximity * proximity * (3 - 2 * proximity)))
            }
        }
        return Array(lines.prefix(64))
    }

    private static func networkPacket(
        _ nodes: [OrbPoint], index: Int, size: ThinkingOrbSize, time: Double
    ) -> OrbDot {
        let duration = size == .inline ? 3.1 : 2.4
        let clock = time / duration + Double(index) * 0.23
        let epoch = Int(Darwin.floor(clock).truncatingRemainder(dividingBy: Double(nodes.count)))
        let phase = clock - Darwin.floor(clock)
        let start = (epoch * 3 + index * 7) % nodes.count
        let end = (start + 3 + index * 2) % nodes.count
        let point = surfacePoint(nodes[start], nodes[end], amount: phase)
        let envelope = min(1, min(phase, 1 - phase) / 0.16)
        let mark = sphereDot(point, size: size, emphasis: 1.25, scale: 1.6)
        return OrbDot(
            point: mark.point, radius: mark.radius, opacity: mark.opacity,
            visibility: envelope * envelope * (3 - 2 * envelope))
    }

    static func surfacePoint(_ start: OrbPoint, _ end: OrbPoint, amount: Double) -> OrbPoint {
        let product = start.horizontal * end.horizontal + start.vertical * end.vertical + start.depth * end.depth
        let angle = Darwin.acos(min(1, max(-1, product)))
        guard angle > 0.000_001 else { return start }
        let arc = Darwin.sin(angle)
        if arc <= 0.000_001 {
            let origin = SIMD3(start.horizontal, start.vertical, start.depth)
            let destination = SIMD3(end.horizontal, end.vertical, end.depth)
            let perpendicular = destination - origin * product
            let length = magnitude(perpendicular)
            let fallback =
                abs(start.horizontal) < 0.9
                ? SIMD3(0, origin.z, -origin.y)
                : SIMD3(-origin.z, 0, origin.x)
            let tangent = length > 0.000_000_01 ? perpendicular / length : fallback / magnitude(fallback)
            let extent = Darwin.atan2(length, product) * amount
            let point = origin * Darwin.cos(extent) + tangent * Darwin.sin(extent)
            return OrbPoint(horizontal: point.x, vertical: point.y, depth: point.z)
        }
        let first = Darwin.sin((1 - amount) * angle) / arc
        let second = Darwin.sin(amount * angle) / arc
        return OrbPoint(
            horizontal: start.horizontal * first + end.horizontal * second,
            vertical: start.vertical * first + end.vertical * second, depth: start.depth * first + end.depth * second)
    }

    private static func magnitude(_ vector: SIMD3<Double>) -> Double {
        Darwin.sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
    }
}
