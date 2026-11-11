import Darwin

struct OrbPoint: Equatable, Sendable {
    var horizontal: Double
    var vertical: Double
    var depth: Double

    func rotated(yaw: Double, tilt: Double = 0.35) -> Self {
        let across = horizontal * Darwin.cos(yaw) + depth * Darwin.sin(yaw)
        let behind = depth * Darwin.cos(yaw) - horizontal * Darwin.sin(yaw)
        return Self(
            horizontal: across, vertical: vertical * Darwin.cos(tilt) - behind * Darwin.sin(tilt),
            depth: vertical * Darwin.sin(tilt) + behind * Darwin.cos(tilt))
    }
}

struct OrbDot: Equatable, Sendable {
    let point: OrbPoint
    let radius: Double
    let opacity: Double
    var visibility: Double = 1
}

struct OrbLine: Equatable, Sendable {
    let start: OrbPoint
    let end: OrbPoint
    let opacity: Double
    var visibility: Double = 1
}

enum OrbMark: Equatable, Sendable {
    case dot(OrbDot)
    case line(OrbLine)

    var depth: Double {
        switch self {
        case .dot(let dot): dot.point.depth
        case .line(let line): (line.start.depth + line.end.depth) / 2
        }
    }

    var visibility: Double {
        switch self {
        case .dot(let dot): dot.visibility
        case .line(let line): line.visibility
        }
    }

    var opacity: Double {
        switch self {
        case .dot(let dot): dot.opacity
        case .line(let line): line.opacity
        }
    }
}

struct OrbFrame: Equatable, Sendable {
    var dots: [OrbDot]
    var lines: [OrbLine] = []

    /// Merges the sorted dots and lines, so that a near line covers a far dot.
    var marks: [OrbMark] {
        var result: [OrbMark] = []
        result.reserveCapacity(dots.count + lines.count)
        var dotIndex = dots.startIndex
        var lineIndex = lines.startIndex
        while dotIndex < dots.endIndex || lineIndex < lines.endIndex {
            let line = lineIndex < lines.endIndex ? OrbMark.line(lines[lineIndex]) : nil
            let dot = dotIndex < dots.endIndex ? OrbMark.dot(dots[dotIndex]) : nil
            if let line, dot.map({ line.depth < $0.depth }) ?? true {
                result.append(line)
                lineIndex += 1
            } else if let dot {
                result.append(dot)
                dotIndex += 1
            }
        }
        return result
    }
}

/// The frame boundary is deterministic: normalized geometry, sorted back to front.
/// No display, clock, random seed, or workflow state is read here.
enum OrbGeometry {
    static let representativeTime = 0.6

    /// `level` is the voice level of the listening state, from 0 (rest) to 1; other states ignore it.
    static func frame(state: ThinkingOrbState, size: ThinkingOrbSize, time: Double, level: Double = 0) -> OrbFrame {
        let time = time.isFinite ? max(0, time) : representativeTime
        let level = level.isFinite ? min(1, max(0, level)) : 0
        switch state {
        case .working: return working(size: size, time: time)
        case .searching, .solving, .listening: return globe(state: state, size: size, time: time, level: level)
        case .connecting: return connecting(size: size, time: time)
        case .weaving: return weaving(size: size, time: time)
        case .composing: return composing(size: size, time: time)
        case .breathing: return breathing(size: size, time: time)
        case .shaping: return shaping(size: size, time: time)
        }
    }

    static func dot(_ point: OrbPoint, size: ThinkingOrbSize, emphasis: Double = 1) -> OrbDot {
        let depth = min(1, max(0, (point.depth + 1) / 2))
        return OrbDot(
            point: point, radius: (size == .inline ? 0.6 : 1.0) * (0.65 + depth * 0.35),
            opacity: (0.3 + depth * 0.65) * emphasis)
    }

    static func sorted(_ dots: [OrbDot], lines: [OrbLine] = []) -> OrbFrame {
        OrbFrame(
            dots: dots.sorted { $0.point.depth < $1.point.depth },
            lines: lines.sorted { $0.start.depth + $0.end.depth < $1.start.depth + $1.end.depth })
    }
}
