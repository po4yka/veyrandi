import Foundation

struct NativeRulePassage: Equatable, Sendable {
    static let mark = 36.0
    static let gap = 10.0
    static let lead = 20.0
    static let visit = Motion.lumenDuration * 2

    let gates: Int
    let width: Double
    let time: Double

    static func center(_ gate: Int) -> Double { mark / 2 + Double(gate) * (mark + gap) }

    var turn: Double { Self.center(max(gates - 1, 0)) }
    var goal: Double { max(width - Self.mark / 2, turn) }
    var moving: Bool { time > 0 && time < 0.8 }
    var record: Double { -Self.lead + (goal + Self.lead) * Motion.phase(time, in: 0...0.8) }

    var sorted: Double { min(max((record - turn) / (Self.mark / 2 + Self.gap), 0), 1) }
    var painted: Double { max(record, turn) }
    var drained: Double { 1 - Motion.phase(time, in: 0...0.12) }
    var fill: Double { max(drained, Motion.phase(time, in: 0.76...1)) }

    func lift(_ gate: Int) -> Double {
        moving ? max(0, 1 - abs(record - Self.center(gate)) / Self.mark) : 0
    }
}
