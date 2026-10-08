/// Non-overlapping marks that share a quantized style use one Canvas path.
struct OrbBatch: Equatable, Sendable {
    enum Kind: Equatable, Sendable { case dots, lines }

    static let opacityStep = 1.0 / 32
    let kind: Kind
    let opacity: Double
    var marks: [OrbMark]
    var visibility: Double = 1

    init(mark: OrbMark) {
        kind = mark.kind
        opacity = (mark.opacity / Self.opacityStep).rounded() * Self.opacityStep
        visibility = (mark.visibility / Self.opacityStep).rounded() * Self.opacityStep
        marks = [mark]
    }

    func sharesStyle(with other: Self) -> Bool {
        kind == other.kind && opacity == other.opacity && visibility == other.visibility
    }
}

extension OrbMark {
    var kind: OrbBatch.Kind {
        if case .line = self { .lines } else { .dots }
    }
}

extension OrbFrame {
    /// A depth-order dependency is retained for every pair of overlapping bounds.
    /// Ready marks cannot overlap each other, so one fill cannot change their compositing.
    func batches(size: ThinkingOrbSize, scale: Double? = nil) -> [OrbBatch] {
        let ordered = marks
        let styles = ordered.map(OrbBatch.init)
        let bounds = ordered.map { OrbMarkBounds(mark: $0, size: size, scale: scale ?? size.points * 0.38) }
        var dependencies = OrbBatchDependencies(bounds: bounds)
        var result: [OrbBatch] = []
        while let first = dependencies.remaining.firstIndex(of: true) {
            let ready = ordered.indices.filter {
                dependencies.remaining[$0] && dependencies.incoming[$0] == 0
                    && styles[first].sharesStyle(with: styles[$0])
            }
            var batch = styles[first]
            batch.marks = ready.map { ordered[$0] }
            result.append(batch)
            dependencies.remove(ready)
        }
        return result
    }
}

private struct OrbBatchDependencies {
    var remaining: [Bool]
    var incoming: [Int]
    var outgoing: [[Int]]

    init(bounds: [OrbMarkBounds]) {
        remaining = Array(repeating: true, count: bounds.count)
        incoming = Array(repeating: 0, count: bounds.count)
        outgoing = Array(repeating: [], count: bounds.count)
        for near in bounds.indices {
            for far in 0..<near where bounds[far].overlaps(bounds[near]) {
                incoming[near] += 1
                outgoing[far].append(near)
            }
        }
    }

    mutating func remove(_ indices: [Int]) {
        for index in indices {
            remaining[index] = false
            for next in outgoing[index] { incoming[next] -= 1 }
        }
    }
}

private struct OrbMarkBounds {
    let left: Double
    let right: Double
    let top: Double
    let bottom: Double

    init(mark: OrbMark, size: ThinkingOrbSize, scale: Double) {
        let start: OrbPoint
        let end: OrbPoint
        let radius: Double
        switch mark {
        case .dot(let dot):
            start = dot.point
            end = dot.point
            radius = dot.radius
        case .line(let line):
            start = line.start
            end = line.end
            radius = size == .inline ? 0.25 : 0.375
        }
        // Half a point covers one antialiased pixel on both 2x and 3x displays.
        let padding = radius + 0.5
        left = min(start.horizontal, end.horizontal) * scale - padding
        right = max(start.horizontal, end.horizontal) * scale + padding
        top = min(start.vertical, end.vertical) * scale - padding
        bottom = max(start.vertical, end.vertical) * scale + padding
    }

    func overlaps(_ other: Self) -> Bool {
        left <= other.right && right >= other.left && top <= other.bottom && bottom >= other.top
    }
}
