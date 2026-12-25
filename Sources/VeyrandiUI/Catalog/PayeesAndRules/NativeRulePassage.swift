import SwiftUI

struct NativeRulePassage: Equatable, Sendable {
    static let mark = 36.0
    static let largeMark = 48.0
    static let gap = 10.0
    static let lead = 20.0
    static let check = 0.45
    static let arrival = 0.9

    let gates: Int
    let width: Double
    let time: Double

    static func center(_ gate: Int) -> Double { mark / 2 + Double(gate) * (mark + gap) }

    var turn: Double { Self.center(max(gates - 1, 0)) }
    var goal: Double { max(width - Self.mark / 2, turn) }
    var moving: Bool { time > 0 && time < Self.arrival }
    var record: Double {
        -Self.lead + (turn + Self.lead) * settled(0...Self.check)
            + (goal - turn) * settled(Self.check...Self.arrival)
    }

    var tail: ClosedRange<Double>? {
        let start = max(record - Self.lead, -Self.lead), end = min(record, turn)
        return moving && start < end ? start...end : nil
    }

    var sorted: Double { min(max((record - turn) / (Self.mark / 2 + Self.gap), 0), 1) }
    var painted: Double { max(record, turn) }
    var drained: Double { 1 - settled(0...0.2) }
    var fill: Double { max(drained, settled(0.7...1)) }

    func lift(_ gate: Int) -> Double {
        moving ? max(0, 1 - abs(record - Self.center(gate)) / Self.mark) : 0
    }

    private func settled(_ window: ClosedRange<Double>) -> Double {
        let part = (time - window.lowerBound) / (window.upperBound - window.lowerBound)
        return Motion.unitCurve.value(at: min(max(part, 0), 1))
    }
}
