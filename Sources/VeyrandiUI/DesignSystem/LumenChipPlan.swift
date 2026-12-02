import CoreGraphics

struct LumenChipPlan: Sendable, Equatable {
    static let capHeight: CGFloat = 0.70
    static let inset: CGFloat = 0.2
    static let beadSide: CGFloat = 0.78
    static let tail: CGFloat = 2.75
    static let gap: CGFloat = -0.1455
    static let edge: CGFloat = 0.0636
    static let glyphFit: CGFloat = 0.47
    static let glyphInk: CGFloat = 0.87
    static let glyphDrop: CGFloat = 0.027

    let capsule: CGRect
    let bead: CGRect
    let direction: CGFloat
    let light: CGVector
    let unit: CGFloat

    var step: CGFloat { capsule.height / 8 }
    var center: CGPoint { CGPoint(x: bead.midX, y: bead.midY) }
    var side: CGFloat { bead.width }
    var trail: CGFloat { direction > 0 ? capsule.maxX : capsule.minX }
    var length: CGFloat { max(abs(trail - bead.midX), 1) }
    var glyphScale: CGFloat { side * Self.glyphFit / (unit * Self.glyphInk) }

    init(glyph: CGRect, runs: CGRect, baseline: CGFloat, light: CGVector, unit: CGFloat, open: Bool) {
        let cap = unit * Self.capHeight
        let height = cap + 2 * unit * Self.inset
        let top = baseline - cap - unit * Self.inset
        let direction: CGFloat = runs.midX >= glyph.midX ? 1 : -1
        let side = height * Self.beadSide
        let start = direction > 0 ? min(glyph.minX, runs.minX) : max(glyph.maxX, runs.maxX)
        let origin = start + direction * height / 2
        let end = (direction > 0 ? runs.maxX : runs.minX) + (open ? direction * Self.tail * height / 8 : 0)
        self.direction = direction
        self.unit = unit
        self.light = CGVector(dx: light.dx * direction, dy: light.dy)
        bead = CGRect(x: origin - side / 2, y: top + (height - side) / 2, width: side, height: side)
        capsule = CGRect(x: min(start, end), y: top, width: abs(end - start), height: height)
    }
}

struct LumenChipCast: Sendable, Equatable {
    enum Role: Sendable {
        case rest, leaving, arriving
    }

    static let rest = LumenChipCast()
    static let soft: CGFloat = 70
    static let turnShare = 0.6
    static let fadeShare = 0.33

    var role = Role.rest
    var ease = 1.0
    var calm = false

    var flow: Double { pow(min(max(ease, 0), 1), 1.8) }
    var turn: Double { min(flow / Self.turnShare, 1) }
    var others: Double { role == .leaving ? max(0, 1 - flow / Self.fadeShare) : 1 }
    var later: Double { role == .arriving ? min(max((flow - Self.fadeShare) / 0.4, 0), 1) : others }
    var plain: Double {
        switch role {
        case .rest: 1
        case .leaving: 1 - flow
        case .arriving: flow
        }
    }

    func front(span: CGFloat) -> CGFloat { CGFloat(flow) * (span + Self.soft) }

    func shown(at place: CGFloat, span: CGFloat) -> Double {
        switch role {
        case .rest: return 1
        case .arriving: return min(max(Double((front(span: span) - place) / Self.soft), 0), 1)
        case .leaving:
            let front = front(span: span)
            let early = 0.5 * min(Double(front) / 35, 1)
            let passed = min(max(Double((front - place) / Self.soft) + early, 0), 1)
            return 1 - passed
        }
    }
}
