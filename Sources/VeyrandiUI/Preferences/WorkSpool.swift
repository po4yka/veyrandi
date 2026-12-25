import CoreGraphics

struct WorkSpool: Hashable, Sendable {
    static let day = 8.0
    static let week = 5
    static let mostMarks = 40
    private static let mostHours = 8e8

    let turns: Double
    let marks: Double
    let daysPerMark: Int

    init(hours: Double) {
        let hours = min(max((hours * 1e6).rounded() / 1e6, 0), Self.mostHours)
        let days = (hours / Self.day).rounded(.up)
        let past = max(days - 1, 0)
        let weeks = (past / Double(Self.week * Self.mostMarks)).rounded(.up)
        daysPerMark = past > Double(Self.mostMarks) ? Self.week * Int(weeks) : 1
        turns = hours - past * Self.day
        marks = past / Double(daysPerMark)
    }

    struct Spiral {
        let center: CGPoint
        let outer: Double
        let inner: Double

        func point(at turn: Double) -> CGPoint {
            let radius = outer - (outer - inner) * turn / WorkSpool.day
            let angle = (turn - 0.25) * 2 * .pi
            return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        }

        func points(from start: Double, to end: Double) -> [CGPoint] {
            guard end > start else { return [] }
            let steps = max(Int(((end - start) * 72).rounded(.up)), 1)
            return (0...steps).map { point(at: start + (end - start) * Double($0) / Double(steps)) }
        }
    }

    static func angle(ofMark index: Int) -> Double {
        let weeks = mostMarks / week
        let place = (Double(index / week) + (Double(index % week) + 0.5) / (Double(week) + 0.8)) / Double(weeks)
        return (place - 0.25) * 2 * .pi
    }
}
