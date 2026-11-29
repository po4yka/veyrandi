#if DEBUG
    import Foundation

    enum LumenLabFanForm: String, CaseIterable, Sendable {
        case prism
        case open
        case wide

        var hasPrism: Bool { self != .open }
    }

    enum LumenLabFanTexture: String, CaseIterable, Sendable {
        case lines
        case soft
        case dense

        var body: Double {
            switch self {
            case .lines: 0
            case .soft: 0.24
            case .dense: 0.42
            }
        }

        var inner: (start: Double, end: Double) {
            switch self {
            case .lines: (0.85, 0.85)
            case .soft: (0.3, 0.65)
            case .dense: (0.45, 0.8)
            }
        }

        var edge: (start: Double, end: Double) {
            switch self {
            case .lines: (0.85, 0.85)
            case .soft: (0.55, 1)
            case .dense: (0.8, 1)
            }
        }
    }

    struct LumenLabFanOptions: Equatable, Sendable {
        var figure = false
        var decimals = false
        var threadLights = false
        var least = true
        var hiddenFan = true
        var press = true
        var list = true
        var band = LumenHeroBand.limit
        var glowBand = true

        init(words: [String] = []) {
            figure = words.contains("figure")
            decimals = words.contains("decimals")
            threadLights = words.contains("lights")
            least = !words.contains("nomin")
            hiddenFan = !words.contains("hiddenempty")
            press = !words.contains("select")
            list = !words.contains("nolist")
            band = words.contains("band30") ? 0.3 : LumenHeroBand.limit
            glowBand = !words.contains("noglow")
        }
    }

    enum LumenLabFanShares {
        static func whole(_ amounts: [Double], into units: Int) -> [Int] {
            let parts = amounts.map { $0.isFinite ? max(0, $0) : 0 }
            let total = parts.reduce(0, +)
            guard total > 0, units > 0 else { return parts.map { _ in 0 } }
            let shares = parts.map { $0 / total * Double(units) }
            var counts = shares.map { Int($0) }
            let left = shares.indices.map { shares[$0] - Double(counts[$0]) }
            let order = shares.indices.sorted { left[$0] != left[$1] ? left[$0] > left[$1] : $0 < $1 }
            for index in order.prefix(max(units - counts.reduce(0, +), 0)) { counts[index] += 1 }
            return counts
        }

        static func threads(_ amounts: [Double], least: Bool = true) -> [Int] {
            var counts = whole(amounts, into: LumenLabThread.count)
            guard least else { return counts }
            for index in counts.indices where amounts[index] > 0 && counts[index] == 0 {
                guard let donor = counts.indices.max(by: { counts[$0] < counts[$1] }), counts[donor] > 1 else { break }
                counts[donor] -= 1
                counts[index] = 1
            }
            return counts
        }

        static func hidden(groups: Int) -> [Int] {
            whole(Array(repeating: 1, count: max(groups, 1)), into: LumenLabThread.count)
        }
    }

    struct LumenLabFanLayout: Equatable, Sendable {
        static let pitch = 2.3
        static let steps = 32
        static let head = 3.6
        static let depth = 12.0
        static let lean = 0.268
        static let margin = 8.0
        static let zone = 24.0
        static let peel = 8.0
        static let shoulder = 0.3

        let counts: [Int]
        let width: Double
        let form: LumenLabFanForm
        let row: Double
        var keep: [Int] = []

        var bundle: Double { Double(LumenLabThread.count) * Self.pitch }
        var gap: Double { form == .wide ? 8 : 14 }
        var text: Double { form == .wide ? min(max(0.28 * width, 96), 120) : min(max(0.36 * width, 118), 160) }
        var finish: Double { width - text - 8 }
        var entry: Double { min(max(0.1 * width, 28), 48) }
        var heights: [Double] {
            counts.indices.map {
                counts[$0] > 0 ? max(row, Double(counts[$0] - 1) * Self.pitch + gap) : (keep.contains($0) ? row : 0)
            }
        }
        var listed: [Int] { counts.indices.filter { counts[$0] > 0 || keep.contains($0) } }
        var height: Double { max(heights.reduce(0, +), bundle + 2 * Self.margin + 2) }
        var middle: Double { height / 2 }
        var top: Double { middle - bundle / 2 - Self.margin }
        var bottom: Double { middle + bundle / 2 + Self.margin }
        var shown: [Int] { counts.indices.filter { counts[$0] > 0 } }

        static func ramp(_ value: Double) -> Double {
            let part = min(max(value, 0), 1)
            return part * part * (3 - 2 * part)
        }

        static func slope(_ value: Double) -> Double {
            let part = min(max(value, 0), 1)
            return ramp(min(part, 1 - part) / shoulder) / (1 - shoulder)
        }

        static func ease(_ value: Double) -> Double {
            let part = min(max(value, 0), 1)
            guard part <= 0.5 else { return 1 - ease(1 - part) }
            guard part < shoulder else { return (part - shoulder / 2) / (1 - shoulder) }
            let turn = part / shoulder
            return shoulder * turn * turn * turn * (1 - turn / 2) / (1 - shoulder)
        }

        func first(_ group: Int) -> Int { counts.prefix(group).reduce(0, +) }

        func group(of thread: Int) -> Int {
            counts.indices.first { thread < first($0) + counts[$0] } ?? max(counts.count - 1, 0)
        }

        func level(_ thread: Int) -> Double {
            middle + (Double(thread) - Double(LumenLabThread.count - 1) / 2) * Self.pitch
        }

        func center(_ group: Int) -> Double {
            middle + (Double(first(group)) + Double(counts[group] - 1) / 2 - Double(LumenLabThread.count - 1) / 2)
                * Self.pitch
        }

        func band(_ group: Int) -> ClosedRange<Double> {
            let heights = heights
            let start = (height - heights.reduce(0, +)) / 2 + heights.prefix(group).reduce(0, +)
            return start...(start + heights[group])
        }

        func target(_ group: Int) -> Double {
            let band = band(group)
            return (band.lowerBound + band.upperBound) / 2
        }

        func rise(_ group: Int) -> Double { target(group) - center(group) }

        var reach: Double { form.hasPrism ? Self.lean * (bottom - top) + Self.depth : Self.zone }

        func enter(_ level: Double) -> Double {
            form.hasPrism ? entry + Self.lean * (level - top) : entry
        }

        func face(_ level: Double) -> Double {
            form.hasPrism ? enter(level) + Self.depth : entry
        }

        func start(_ group: Int) -> Double {
            let rise = rise(group)
            let rank = shown.filter { (self.rise($0) < 0) == (rise < 0) && abs(self.rise($0)) > abs(rise) }.count
            return entry + reach + 2 + Self.peel * Double(rank)
        }

        func lean(_ group: Int, at part: Double) -> Double {
            rise(group) * Self.slope(part) / (finish - Self.head / 2 - start(group))
        }

        func point(_ thread: Int, at part: Double) -> CGPoint {
            let group = group(of: thread)
            let start = start(group)
            let lean = lean(group, at: part)
            let norm = (1 + lean * lean).squareRoot()
            let offset = (Double(thread - first(group)) - Double(counts[group] - 1) / 2) * Self.pitch
            return CGPoint(
                x: start + (finish - Self.head / 2 - start) * part - offset * lean / norm,
                y: center(group) + rise(group) * Self.ease(part) + offset / norm)
        }

        func lead(_ thread: Int) -> [CGPoint] {
            let level = level(thread)
            return [CGPoint(x: 0, y: level), CGPoint(x: face(level), y: level)]
        }

        func fan(_ thread: Int) -> [CGPoint] {
            let level = level(thread)
            return [CGPoint(x: face(level), y: level)]
                + (0...Self.steps).map { point(thread, at: Double($0) / Double(Self.steps)) }
        }

        func group(at point: CGPoint) -> Int? {
            let shown = shown
            if point.x >= finish - Self.head {
                return shown.first { band($0).contains(point.y) }
            }
            return shown.min { away($0, from: point) < away($1, from: point) }
        }

        private func away(_ group: Int, from point: CGPoint) -> Double {
            let start = start(group)
            let part = (point.x - start) / (finish - Self.head / 2 - start)
            let half = Double(counts[group]) * Self.pitch / 2
            return max(abs(center(group) + rise(group) * Self.ease(part) - point.y) - half, 0)
        }
    }
#endif
