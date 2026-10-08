import Darwin

/// A small reversible sequence. A turn leaves its own selection coordinate unchanged.
private enum OrbSolveAxis {
    case horizontal, vertical, depth

    func contains(_ point: OrbPoint) -> Bool {
        switch self {
        case .horizontal: point.horizontal > 0.18
        case .vertical: point.vertical < -0.18
        case .depth: abs(point.depth) < 0.5
        }
    }

    func turn(_ point: OrbPoint, angle: Double) -> OrbPoint {
        let cosine = Darwin.cos(angle)
        let sine = Darwin.sin(angle)
        switch self {
        case .horizontal:
            return OrbPoint(
                horizontal: point.horizontal, vertical: point.vertical * cosine - point.depth * sine,
                depth: point.vertical * sine + point.depth * cosine)
        case .vertical:
            return OrbPoint(
                horizontal: point.horizontal * cosine + point.depth * sine, vertical: point.vertical,
                depth: point.depth * cosine - point.horizontal * sine)
        case .depth:
            return OrbPoint(
                horizontal: point.horizontal * cosine - point.vertical * sine,
                vertical: point.horizontal * sine + point.vertical * cosine, depth: point.depth)
        }
    }
}

extension OrbGeometry {
    private static let solveAxes: [OrbSolveAxis] = [.horizontal, .vertical, .depth, .depth, .vertical, .horizontal]
    private static let solveDirections: [Double] = [1, -1, 1, -1, 1, -1]

    static func solvingDot(_ sample: OrbPoint, size: ThinkingOrbSize, time: Double) -> OrbDot {
        let slot = size == .inline ? 0.9 : 0.72
        let rest = size == .inline ? 1.2 : 1.08
        let local = time.truncatingRemainder(dividingBy: slot * 6 + rest)
        let active = min(6, Int(local / slot))
        let fraction = min(1, (local - Double(active) * slot) / (slot * 0.75))
        let eased = fraction * fraction * (3 - 2 * fraction)
        var point = sample
        var emphasized = false
        for index in solveAxes.indices where index <= active {
            let axis = solveAxes[index]
            guard axis.contains(point) else { continue }
            let amount = index < active ? 1 : eased
            point = axis.turn(point, angle: solveDirections[index] * .pi / 2 * amount)
            if index == active { emphasized = true }
        }
        let yaw = time * (size == .inline ? 0.8 : 1.0)
        let tilt = 0.35 + 0.08 * Darwin.sin(time * 0.9)
        return sphereDot(
            point.rotated(yaw: yaw, tilt: tilt), size: size,
            emphasis: emphasized ? 1.2 : 0.88, scale: emphasized ? 1.22 : 1)
    }
}
