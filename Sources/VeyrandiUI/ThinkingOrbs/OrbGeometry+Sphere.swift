import Darwin

extension OrbGeometry {
    // Equal angular spacing along each ring prevents a dense patch at either pole.
    static let inlineSphere = sphere(bands: 4, columns: 12)
    static let regularSphere = sphere(bands: 8, columns: 24)

    static func sphere(bands: Int, columns: Int) -> [OrbPoint] {
        (0..<bands).flatMap { band in
            let latitude = (Double(band) + 0.5) / Double(bands) * .pi
            let count = max(3, Int((Double(columns) * Darwin.sin(latitude)).rounded()))
            return (0..<count).map { column in
                let longitude = Double(column) / Double(count) * 2 * .pi
                return OrbPoint(
                    horizontal: Darwin.sin(latitude) * Darwin.cos(longitude), vertical: Darwin.cos(latitude),
                    depth: Darwin.sin(latitude) * Darwin.sin(longitude))
            }
        }
    }

    static func globe(state: ThinkingOrbState, size: ThinkingOrbSize, time: Double, level: Double = 0) -> OrbFrame {
        let samples = size == .inline ? inlineSphere : regularSphere
        let dots = samples.map { sample in
            switch state {
            case .searching:
                return searchingDot(sample, size: size, time: time)
            case .solving:
                return solvingDot(sample, size: size, time: time)
            default:
                return listeningDot(sample, size: size, time: time, level: level)
            }
        }
        return sorted(dots)
    }

    /// A voice level widens the wave. The dot emphasis follows the rest wave, so it keeps its range.
    private static func listeningDot(
        _ sample: OrbPoint, size: ThinkingOrbSize, time: Double, level: Double
    ) -> OrbDot {
        let latitude = Darwin.acos(sample.vertical)
        let firstSpeed = size == .inline ? 7.8 : 9.0
        let secondSpeed = size == .inline ? 4.7 : 5.3
        let rest =
            0.12 * Darwin.sin(latitude * 5.2 - time * firstSpeed)
            + 0.07 * Darwin.sin(latitude * 8.3 + time * secondSpeed)
        let wave = level == 0 ? rest : rest * (1 + level * 0.8)
        let point = OrbPoint(
            horizontal: sample.horizontal * (1 + wave), vertical: sample.vertical,
            depth: sample.depth * (1 + wave))
        let crest = (rest + 0.19) / 0.38
        let yaw = time * (size == .inline ? 0.62 : 0.8)
        return sphereDot(
            point.rotated(yaw: yaw), size: size, emphasis: 0.78 + crest * 0.45, scale: 0.8 + crest * 0.55)
    }

    private static func searchingDot(_ sample: OrbPoint, size: ThinkingOrbSize, time: Double) -> OrbDot {
        let speed = size == .inline ? 0.72 : 1.0
        let tilt = 0.32 + 0.09 * Darwin.sin(time * 0.43)
        let point = sample.rotated(yaw: time * speed, tilt: tilt)
        let longitude = Darwin.atan2(sample.depth, sample.horizontal)
        let scanSpeed = size == .inline ? 10.4 : 8.6
        let ridge = Darwin.pow(max(0, Darwin.cos(longitude - time * scanSpeed)), 14) * max(0, point.depth)
        return sphereDot(point, size: size, emphasis: 0.68 + ridge * 0.58, scale: 1 + ridge * 1.0)
    }

    static func sphereDot(
        _ point: OrbPoint, size: ThinkingOrbSize, emphasis: Double = 1, scale: Double = 1
    ) -> OrbDot {
        let depth = min(1, max(0, (point.depth + 1) / 2))
        return OrbDot(
            point: point, radius: min(1.2, (size == .inline ? 0.48 : 0.66) * (0.82 + depth * 0.18) * scale),
            opacity: min(1, (0.2 + depth * 0.62) * emphasis))
    }

    static func interpolate(_ first: OrbPoint, _ second: OrbPoint, amount: Double) -> OrbPoint {
        OrbPoint(
            horizontal: first.horizontal + (second.horizontal - first.horizontal) * amount,
            vertical: first.vertical + (second.vertical - first.vertical) * amount,
            depth: first.depth + (second.depth - first.depth) * amount)
    }
}
