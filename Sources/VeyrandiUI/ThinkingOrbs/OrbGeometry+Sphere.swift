import Darwin

extension OrbGeometry {
    // Fixed latitude samples are shared by the three sphere patterns.
    static let inlineSphere = sphere(bands: 4, columns: 12)
    static let regularSphere = sphere(bands: 8, columns: 24)

    static func sphere(bands: Int, columns: Int) -> [OrbPoint] {
        (0..<bands).flatMap { band in
            let latitude = (Double(band) + 0.5) / Double(bands) * .pi
            return (0..<columns).map { column in
                let longitude = Double(column) / Double(columns) * 2 * .pi
                return OrbPoint(
                    horizontal: Darwin.sin(latitude) * Darwin.cos(longitude), vertical: Darwin.cos(latitude),
                    depth: Darwin.sin(latitude) * Darwin.sin(longitude))
            }
        }
    }

    static func globe(state: ThinkingOrbState, size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let samples = size == .inline ? inlineSphere : regularSphere
        let dots = samples.map { sample in
            switch state {
            case .searching:
                let longitude = Darwin.atan2(sample.depth, sample.horizontal)
                let scan = Darwin.pow(max(0, Darwin.cos(longitude - time * 1.6)), 12)
                return dot(sample.rotated(yaw: time * 0.2), size: size, emphasis: 0.45 + scan * 0.55)
            case .solving:
                let band = Darwin.floor((sample.vertical + 1) * 4)
                let offset = Darwin.sin(time * .pi / 4)
                let turn = offset * offset * Darwin.sin(band * 2) * .pi
                return dot(sample.rotated(yaw: turn + time * 0.15), size: size)
            default:
                var point = sample
                point.vertical += Darwin.sin(Darwin.atan2(sample.depth, sample.horizontal) * 3 - time * 2) * 0.1
                return dot(point.rotated(yaw: 0.2), size: size)
            }
        }
        return sorted(dots)
    }

    static let inlineNodes = sphere(bands: 2, columns: 4)
    static let regularNodes = sphere(bands: 3, columns: 6)

    static func connecting(size: ThinkingOrbSize, time: Double) -> OrbFrame {
        let samples = size == .inline ? inlineNodes : regularNodes
        let nodes = samples.map { $0.rotated(yaw: time * 0.25) }
        var dots = nodes.map { dot($0, size: size) }
        var lines: [OrbLine] = []
        for index in nodes.indices {
            let start = nodes[index]
            let end = nodes[(index + 3) % nodes.count]
            let phase = time * 1.4 + Double(index)
            let amount = (Darwin.sin(phase) + 1) / 2
            lines.append(OrbLine(start: start, end: end, opacity: 0.15 + amount * 0.3))
            dots.append(dot(interpolate(start, end, amount: amount), size: size))
        }
        return sorted(dots, lines: lines)
    }

    static func interpolate(_ first: OrbPoint, _ second: OrbPoint, amount: Double) -> OrbPoint {
        OrbPoint(
            horizontal: first.horizontal + (second.horizontal - first.horizontal) * amount,
            vertical: first.vertical + (second.vertical - first.vertical) * amount,
            depth: first.depth + (second.depth - first.depth) * amount)
    }
}
