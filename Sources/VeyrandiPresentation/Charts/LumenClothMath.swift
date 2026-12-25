package import CoreFoundation

package struct LumenCloth: Equatable, Sendable {
    package static let slots = 5
    package static let steps = 0...120
    package static let gap = 2.0
    static let pitch = 5.0
    static let reach = 22.0
    static let idle = 0.25

    package let start: Int
    package let days: Int
    let bands: [[Double]]
    let total: [Double]
    let earlier: [Double]
    let earlierBands: [[Double]]

    package init(bands: [[Double]], earlier: [Double] = [], earlierBands: [[Double]] = []) {
        let bands = Array(bands.prefix(Self.slots))
        let span = bands.map(\.count).max() ?? 0
        let first = (0..<span).first { day in
            (bands + [earlier]).contains { $0.indices.contains(day) && $0[day] != 0 }
        }
        let start = first.flatMap { Double($0) > Double(span) * Self.idle ? $0 : nil } ?? 0
        let shown = { (line: [Double]) in Self.cumulative(line.prefix(span).dropFirst(start)) }
        self.start = start
        days = span - start
        self.bands = bands.map(shown)
        total = shown((0..<span).map { day in bands.reduce(0) { $0 + ($1.indices.contains(day) ? $1[day] : 0) } })
        self.earlier = shown(earlier)
        self.earlierBands = earlierBands.map(shown)
    }

    package var count: Int { bands.count }
    package var hasEarlier: Bool { !earlier.isEmpty }

    static func peak(of bands: [[Double]], and line: [Double]) -> Double {
        let totals = (0..<(bands.map(\.count).max() ?? 0)).map { day in
            bands.reduce(0) { $0 + ($1.indices.contains(day) ? $1[day] : 0) }
        }
        return max(totals.max() ?? 0, line.max() ?? 0)
    }

    static func cumulative(_ amounts: some Sequence<Double>) -> [Double] {
        var sum = 0.0
        return amounts.map { amount in
            sum += amount
            return max(0, sum)
        }
    }

    static func value(_ line: [Double], at place: Double) -> Double {
        guard let last = line.last, place > 0 else { return 0 }
        let index = Int(place)
        guard index < line.count else { return last }
        let start = index > 0 ? line[index - 1] : 0
        let part = place - Double(index)
        return start + (line[index] - start) * part * part * (3 - 2 * part)
    }

    package func end(of day: Int) -> Double {
        Double(min(max(day - start, 0), days - 1) + 1) / Double(max(1, days))
    }

    package func day(at place: Double) -> Int? {
        guard days > 0 else { return nil }
        return start + min(days - 1, max(0, Int((place * Double(days)).rounded(.down))))
    }

    package func pose(focus: Int? = nil) -> LumenClothPose {
        let focus = focus.flatMap { bands.indices.contains($0) ? $0 : nil }
        let all = Array(0..<Self.slots)
        let line = focus.map { earlierBands.indices.contains($0) ? earlierBands[$0] : [] } ?? earlier
        let whole = Self.peak(of: bands, and: earlier)
        let peak = focus.map { Self.peak(of: [bands[$0]], and: line) } ?? whole
        let last = Double(Self.steps.upperBound)
        func sampled(_ line: [Double], _ peak: Double) -> [Double] {
            Self.steps.map { peak > 0 ? Self.value(line, at: Double($0) / last * Double(days)) / peak : 0 }
        }
        let heights = all.map { sampled(bands.indices.contains($0) ? bands[$0] : [], $0 == focus ? peak : whole) }
        var ground = Self.steps.map { _ in focus == nil ? 0.0 : 1 }
        let bases = all.map { band in
            guard band != focus else { return Self.steps.map { _ in 0.0 } }
            defer { ground = zip(ground, heights[band]).map(+) }
            return ground
        }
        return LumenClothPose(
            heights: heights, bases: bases,
            light: all.map { focus == nil || focus == $0 ? 1 : 0 },
            earlier: sampled(line, peak), lead: sampled(focus.map { bands[$0] } ?? total, peak))
    }
}

package struct LumenClothPose: Equatable, Sendable {
    private static let row = LumenCloth.steps.count
    private static let last = LumenCloth.steps.upperBound

    package var vector: LumenSpectrumVector

    init(heights: [[Double]], bases: [[Double]], light: [Double], earlier: [Double], lead: [Double]) {
        vector = .init(values: light + ([earlier, lead] + heights + bases).flatMap(\.self))
    }

    private func value(_ line: Int, _ step: Int) -> Double {
        vector.values[LumenCloth.slots + Self.row * line + step]
    }

    package func light(_ band: Int) -> Double { vector.values[band] }

    package func glow(_ band: Int) -> Double {
        let dark = (0..<LumenCloth.slots).reduce(0) { $0 + 1 - light($1) }
        return light(band) * min(max(dark / Double(LumenCloth.slots - 1), 0), 1)
    }

    package func earlier(_ step: Int) -> Double { value(0, step) }
    package func lead(_ step: Int) -> Double { value(1, step) }
    package func height(_ band: Int, _ step: Int) -> Double { value(2 + band, step) }
    package func base(_ band: Int, _ step: Int) -> Double { value(2 + LumenCloth.slots + band, step) }

    package func step(at place: Double) -> Int {
        Int((min(max(place, 0), 1) * Double(Self.last)).rounded())
    }

    package func band(at point: CGPoint, in size: CGSize, count: Int) -> Int? {
        guard size.width > 0, size.height > 0 else { return nil }
        let step = step(at: point.x / size.width)
        let away = (0..<count).filter { light($0) > 0 && height($0, step) > 0 }.map { band in
            let low = size.height * (1 - base(band, step))
            let high = low - size.height * height(band, step)
            return (band: band, distance: max(high - point.y, point.y - low, 0))
        }
        return away.min { $0.distance < $1.distance }.flatMap { $0.distance <= LumenCloth.reach ? $0.band : nil }
    }

    package func centers(count: Int, height: Double, spacing: Double) -> [Double] {
        let order = (0..<count).sorted { (base($0, Self.last), $0) < (base($1, Self.last), $1) }
        var blocks: [(sum: Double, size: Int)] = []
        for (place, band) in order.enumerated() {
            let middle = height * (base(band, Self.last) + self.height(band, Self.last) / 2)
            var block = (sum: middle - Double(place) * spacing, size: 1)
            while let last = blocks.last, last.sum / Double(last.size) > block.sum / Double(block.size) {
                blocks.removeLast()
                block = (sum: block.sum + last.sum, size: block.size + last.size)
            }
            blocks.append(block)
        }
        let floor = spacing / 2
        let ceiling = max(floor, height - spacing * (Double(count) - 0.5))
        let rises = blocks.flatMap { [Double](repeating: $0.sum / Double($0.size), count: $0.size) }
        var centers = [Double](repeating: 0, count: count)
        for (place, band) in order.enumerated() {
            centers[band] = height - min(max(rises[place], floor), ceiling) - Double(place) * spacing
        }
        return centers
    }

    package func levels(_ band: Int, height: Double) -> [Double] {
        let full = self.height(band, Self.last) * height
        guard full > 0 else { return [] }
        let count = max(1, Int(((full - LumenCloth.gap) / LumenCloth.pitch).rounded()))
        let inset = (full - Double(count - 1) * LumenCloth.pitch) / 2
        return (0..<count).map {
            (inset + Double($0) * LumenCloth.pitch) / height
        }
    }
}
