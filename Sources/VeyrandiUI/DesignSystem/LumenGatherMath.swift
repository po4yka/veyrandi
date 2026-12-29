struct LumenGather: Hashable, Sendable {
    static let ranks = 24

    struct Thread: Hashable, Sendable {
        let level: Double
        let days: ClosedRange<Int>
    }

    let count: Int
    let now: Int
    let stops: [ClosedRange<Int>]
    let levels: [Double]
    let guide: [Double]
    let threads: [Thread]

    init(count: Int, now: Int, stops: [ClosedRange<Int>]) {
        self.init(count: max(count, 1), now: min(max(now, 0), max(count, 1) - 1), stops: stops, levels: [], guide: [])
    }

    init(count: Int, totals: [Double], guide: [Double], stops: [ClosedRange<Int>]) {
        let top = max(totals.max() ?? 0, guide.max() ?? 0)
        guard let last = totals.last, last > 0, totals.count <= count, top.isFinite else {
            self.init(count: count, now: totals.count - 1, stops: stops)
            return
        }
        self.init(
            count: count, now: totals.count - 1, stops: stops, levels: totals.map { max($0 / top, 0) },
            guide: guide.contains { $0 > 0 } ? guide.map { max($0 / top, 0) } : [])
    }

    private init(count: Int, now: Int, stops: [ClosedRange<Int>], levels: [Double], guide: [Double]) {
        self.count = count
        self.now = now
        self.stops = stops
        self.levels = levels
        self.guide = guide
        threads =
            levels.isEmpty
            ? []
            : (0..<Self.ranks).flatMap { rank in
                Self.runs(of: levels, reaching: (Double(rank) + 0.5) / Double(Self.ranks))
            }
    }

    var isFlat: Bool { levels.isEmpty }

    func level(on day: Int) -> Double { levels.indices.contains(day) ? levels[day] : 0 }

    func place(of day: Int) -> Double { Double(day + 1) / Double(count) }

    func nearest(to part: Double) -> Int? {
        let day = part * Double(count) - 1
        let distance = { (stop: Int) in
            max(Double(stops[stop].lowerBound) - day, day - Double(stops[stop].upperBound), 0)
        }
        return stops.indices.min { distance($0) < distance($1) }
    }

    func step(from stop: Int?, forward: Bool) -> Int? {
        guard !stops.isEmpty else { return nil }
        guard let stop else { return forward ? 0 : stops.count - 1 }
        let next = stop + (forward ? 1 : -1)
        return stops.indices.contains(next) ? next : nil
    }

    private static func runs(of levels: [Double], reaching level: Double) -> [Thread] {
        var runs: [Thread] = []
        var start: Int?
        for (day, value) in levels.enumerated() {
            if value >= level {
                start = start ?? day
            } else if let first = start {
                runs.append(.init(level: level, days: first...(day - 1)))
                start = nil
            }
        }
        if let start { runs.append(.init(level: level, days: start...(levels.count - 1))) }
        return runs
    }
}
