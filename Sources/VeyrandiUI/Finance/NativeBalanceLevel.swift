import CoreGraphics

struct NativeBalanceLevel: Equatable, Sendable {
    private struct Step: Equatable, Sendable {
        let place: Double
        let value: Double
    }

    static let calmShare = 0.1

    private let steps: [Step]
    let days: Int
    let current: Double
    let zero: Double?
    private let floor: Double
    private let span: Double

    init?(opening: Double, closings: [Double], firstCurrentDay: Int) {
        guard !closings.isEmpty else { return nil }
        var steps = [Step(place: 0, value: opening)]
        var low = opening
        var high = opening
        for (day, value) in closings.enumerated() where value != steps[steps.count - 1].value {
            steps.append(Step(place: (Double(day) + 0.5) / Double(closings.count), value: value))
            low = min(low, value)
            high = max(high, value)
        }
        let crossesZero = low < 0
        if crossesZero { high = max(high, 0) }
        let span = max(high - low, max(abs(low), abs(high)) * Self.calmShare)
        let floor = (low + high - span) / 2
        self.steps = steps
        days = closings.count
        current = Double(firstCurrentDay) / Double(closings.count)
        self.floor = floor
        self.span = span
        zero = crossesZero ? -floor / span : nil
    }

    func place(of day: Int) -> Double { (Double(day) + 0.5) / Double(days) }

    func day(at place: Double) -> Int { min(max(Int(place * Double(days)), 0), days - 1) }

    func height(of value: Double) -> Double { span > 0 ? (value - floor) / span : 0.5 }

    func height(on day: Int) -> Double { heights(at: [place(of: day)])[0].after }

    var turns: [Double] { steps.map(\.place) }

    var stops: [Int] { Set([0, days - 1] + turns.map { day(at: $0) }).sorted() }

    func firstChange(from old: Self) -> Double {
        var (left, right) = (0, 0)
        while true {
            let place = max(old.steps[left].place, steps[right].place)
            if old.steps[left].value != steps[right].value { return place }
            let next = (
                left + 1 < old.steps.count ? old.steps[left + 1].place : 1,
                right + 1 < steps.count ? steps[right + 1].place : 1
            )
            if next.0 >= 1, next.1 >= 1 { return 1 }
            if next.0 <= next.1 { left += 1 }
            if next.1 <= next.0 { right += 1 }
        }
    }

    func heights(at places: [Double]) -> [(before: Double, after: Double)] {
        var index = 0
        return places.map { place in
            let before = height(of: steps[index].value)
            while index + 1 < steps.count, steps[index + 1].place <= place { index += 1 }
            return (before, height(of: steps[index].value))
        }
    }
}

struct NativeBalanceBend: Equatable, Sendable {
    static let reach = 0.5
    static let gap: CGFloat = 12

    let old: NativeBalanceLevel
    let new: NativeBalanceLevel
    let origin: Double

    init(from old: NativeBalanceLevel, to new: NativeBalanceLevel) {
        self.old = old
        self.new = new
        origin = new.firstChange(from: old)
    }

    func part(at place: Double, progress: Double) -> Double {
        let distance = abs(place - origin) / max(origin, 1 - origin)
        let start = distance * (1 - Self.reach)
        return Motion.phase(progress, in: start...(start + Self.reach))
    }

    func outline(progress: Double, in rect: CGRect) -> [CGPoint] {
        guard rect.width > 0 else { return [] }
        let turns = Set(old.turns).union(new.turns).union([1]).sorted()
        let places = Self.filled(progress < 1 ? turns : new.turns + [1], gap: Self.gap / rect.width)
        let start = old.heights(at: places)
        let end = new.heights(at: places)
        var points: [CGPoint] = []
        for (index, place) in places.enumerated() {
            let part = part(at: place, progress: progress)
            for (from, goal) in [(start[index].before, end[index].before), (start[index].after, end[index].after)] {
                let height = from + (goal - from) * part
                let point = CGPoint(x: rect.minX + place * rect.width, y: rect.maxY - height * rect.height)
                if let last = points.last, abs(last.x - point.x) + abs(last.y - point.y) < 0.01 { continue }
                points.append(point)
            }
        }
        return points
    }

    private static func filled(_ places: [Double], gap: Double) -> [Double] {
        zip(places, places.dropFirst()).flatMap { start, end in
            let parts = max(Int((end - start) / gap), 1)
            return (0..<parts).map { start + (end - start) * Double($0) / Double(parts) }
        } + [1]
    }
}
