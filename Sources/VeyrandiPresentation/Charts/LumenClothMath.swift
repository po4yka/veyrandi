package import Foundation

package struct LumenCloth: Equatable, Sendable {
    package static let slots = 5
    package static let steps = 0...120
    package static let gap = 2.0
    static let pitch = 5.0
    static let reach = 22.0

    package let days: Int
    let bands: [[Double]]
    let earlier: [Double]
    let earlierBands: [[Double]]

    package init(days: Int, bands: [[Double]], earlier: [Double] = [], earlierBands: [[Double]] = []) {
        self.days = max(1, days)
        self.bands = bands.prefix(Self.slots).map(Self.cumulative)
        self.earlier = Self.cumulative(Array(earlier.prefix(self.days)))
        self.earlierBands = earlierBands.map { Self.cumulative(Array($0.prefix(max(1, days)))) }
    }

    package var count: Int { bands.count }
    package var covered: Int { min(days, bands.map(\.count).max() ?? 0) }
    package var hasEarlier: Bool { !earlier.isEmpty }

    var top: Double {
        let totals = (0..<covered).map { day in
            bands.reduce(0) { $0 + ($1.indices.contains(day) ? $1[day] : 0) }
        }
        return max(totals.max() ?? 0, earlier.max() ?? 0)
    }

    static func cumulative(_ amounts: [Double]) -> [Double] {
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

    package func end(of day: Int) -> Double { Double(min(day, covered - 1) + 1) / Double(days) }

    package func day(at place: Double) -> Int? {
        guard covered > 0 else { return nil }
        return min(covered - 1, max(0, Int((place * Double(days)).rounded(.down))))
    }

    package func pose(focus: Int? = nil) -> LumenClothPose {
        let focus = focus.flatMap { bands.indices.contains($0) ? $0 : nil }
        let all = Array(0..<Self.slots)
        let order = focus.map { first in [first] + all.filter { $0 != first } } ?? all
        let scale = top > 0 ? top : 1
        let last = Double(Self.steps.upperBound)
        func sampled(_ line: [Double], over span: Int) -> [Double] {
            Self.steps.map { Self.value(line, at: Double($0) / last * Double(span)) / scale }
        }
        let line = focus.map { earlierBands.indices.contains($0) ? earlierBands[$0] : [] } ?? earlier
        return LumenClothPose(
            now: Double(covered) / Double(days),
            bands: all.map { sampled(bands.indices.contains($0) ? bands[$0] : [], over: covered) },
            under: all.map { band in
                all.map { (order.firstIndex(of: $0) ?? 0) < (order.firstIndex(of: band) ?? 0) ? 1 : 0 }
            },
            light: all.map { focus == nil || focus == $0 ? 1 : 0 },
            earlier: sampled(line, over: days))
    }
}

package struct LumenClothPose: Equatable, Sendable {
    private static let row = LumenCloth.steps.count
    private static let last = LumenCloth.steps.upperBound

    package var vector: LumenSpectrumVector

    init(now: Double, bands: [[Double]], under: [[Double]], light: [Double], earlier: [Double]) {
        vector = .init(values: [now] + light + under.flatMap(\.self) + earlier + bands.flatMap(\.self))
    }

    package var now: Double { vector.values[0] }

    package func light(_ band: Int) -> Double { vector.values[1 + band] }

    package func glow(_ band: Int) -> Double {
        let dark = (0..<LumenCloth.slots).reduce(0) { $0 + 1 - light($1) }
        return light(band) * min(max(dark / Double(LumenCloth.slots - 1), 0), 1)
    }

    package func earlier(_ step: Int) -> Double {
        vector.values[1 + LumenCloth.slots * (LumenCloth.slots + 1) + step]
    }

    package func height(_ band: Int, _ step: Int) -> Double {
        vector.values[1 + LumenCloth.slots * (LumenCloth.slots + 1) + Self.row * (1 + band) + step]
    }

    package func base(_ band: Int, _ step: Int) -> Double {
        (0..<LumenCloth.slots).reduce(0) {
            $0 + vector.values[1 + LumenCloth.slots * (1 + band) + $1] * height($1, step)
        }
    }

    package func lead(_ step: Int) -> Double {
        (0..<LumenCloth.slots).reduce(0) { $0 + light($1) * height($1, step) }
    }

    package func step(at place: Double) -> Int {
        guard now > 0 else { return 0 }
        return Int((min(max(place / now, 0), 1) * Double(Self.last)).rounded())
    }

    package func band(at point: CGPoint, in size: CGSize, count: Int) -> Int? {
        guard size.width > 0, size.height > 0 else { return nil }
        let step = step(at: point.x / size.width)
        let away = (0..<count).filter { height($0, step) > 0 }.map { band in
            let low = size.height * (1 - base(band, step))
            let high = low - size.height * height(band, step)
            return (band: band, distance: max(high - point.y, point.y - low, 0))
        }
        return away.min { $0.distance < $1.distance }.flatMap { $0.distance <= LumenCloth.reach ? $0.band : nil }
    }

    package func centers(count: Int, height: Double, spacing: Double) -> [Double] {
        let order = (0..<count).sorted { base($0, Self.last) < base($1, Self.last) }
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
        return (0..<count).map { (inset + Double($0) * LumenCloth.pitch) / height }
    }
}
