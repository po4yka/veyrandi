import Darwin

extension OrbGeometry {
    static func shaping(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let stage = size == .inline ? 1.1 : 1.0
        let cycle = time.truncatingRemainder(dividingBy: stage * 3) / stage
        let shape = Int(cycle)
        let local = cycle - Double(shape)
        let transition = max(0, (local - 0.6) / 0.4)
        let amount = transition * transition * (3 - 2 * transition)
        let first = OrbShapeSamples.paths[shape]
        let second = OrbShapeSamples.paths[(shape + 1) % 3]
        let path = zip(first, second).map { interpolate($0, $1, amount: amount) }
        let pulse = 1 + 0.014 * Darwin.sin(cycle * 2 * .pi / 3)
        let points = OrbShapeSamples.resample(path, count: size == .inline ? 14 : 24)
        return sorted(
            points.map { point in
                OrbDot(
                    point: OrbPoint(horizontal: point.horizontal * pulse, vertical: point.vertical * pulse, depth: 0),
                    radius: size == .inline ? 0.38 : 0.86, opacity: 0.92)
            })
    }
}

/// Corresponding cached paths start at top-center and move clockwise.
/// Intermediate paths need a new length measurement because blending changes their local speed.
enum OrbShapeSamples {
    static let paths: [[OrbPoint]] = {
        let circle = (0..<192).map { index in
            let angle = Double(index) * 2 * .pi / 192 - .pi / 2
            return OrbPoint(horizontal: Darwin.cos(angle), vertical: Darwin.sin(angle), depth: 0)
        }
        let triangle = [
            OrbPoint(horizontal: 0, vertical: -1, depth: 0),
            OrbPoint(horizontal: Darwin.sqrt(3) / 2, vertical: 0.5, depth: 0),
            OrbPoint(horizontal: -Darwin.sqrt(3) / 2, vertical: 0.5, depth: 0),
        ]
        let square = [
            OrbPoint(horizontal: 0, vertical: -0.78, depth: 0),
            OrbPoint(horizontal: 0.78, vertical: -0.78, depth: 0),
            OrbPoint(horizontal: 0.78, vertical: 0.78, depth: 0),
            OrbPoint(horizontal: -0.78, vertical: 0.78, depth: 0),
            OrbPoint(horizontal: -0.78, vertical: -0.78, depth: 0),
        ]
        return [circle, resample(triangle, count: 192), resample(square, count: 192)]
    }()

    static func resample(_ path: [OrbPoint], count: Int) -> [OrbPoint] {
        let lengths = path.indices.map { index in
            let next = path[(index + 1) % path.count]
            return Darwin.hypot(next.horizontal - path[index].horizontal, next.vertical - path[index].vertical)
        }
        let step = lengths.reduce(0, +) / Double(count)
        var segment = 0
        var passed = 0.0
        return (0..<count).map { index in
            let target = Double(index) * step
            while segment < lengths.count - 1 && passed + lengths[segment] < target {
                passed += lengths[segment]
                segment += 1
            }
            return OrbGeometry.interpolate(
                path[segment], path[(segment + 1) % path.count], amount: (target - passed) / lengths[segment])
        }
    }
}
