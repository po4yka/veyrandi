#if DEBUG
    import CoreGraphics
    import Foundation

    enum WeaveCurve: String, CaseIterable, Hashable, Sendable {
        case bank, cash, savings, deposit, credit, investment

        func height(_ place: Double) -> Double {
            func step(_ at: Double, _ width: Double = 0.07) -> Double {
                let part = min(max((place - at) / width, 0), 1)
                return part * part * (3 - 2 * part)
            }
            switch self {
            case .bank:
                return 0.3 + 0.55 * (step(0.08) + step(0.4) + step(0.72)) - 1.32 * max(place - 0.1, 0)
            case .cash:
                let spent = 0.16 * (step(0.1) + step(0.24) + step(0.36) + step(0.62) + step(0.76) + step(0.9))
                return 0.72 - spent + 0.42 * step(0.5, 0.06)
            case .savings:
                return 0.12 + 0.13 * (step(0.08) + step(0.25) + step(0.42) + step(0.59) + step(0.76) + step(0.93))
                    + 0.1 * place
            case .deposit: return 0.42 + 0.14 * place + 0.32 * step(0.78, 0.08)
            case .credit:
                return -0.72 * (min(place / 0.44, 1) - step(0.44, 0.06))
                    - 0.62 * (min(max(place - 0.5, 0) / 0.42, 1) - step(0.92, 0.06))
            case .investment:
                return 0.24 + 0.5 * place + 0.11 * sin(place * 11) + 0.05 * sin(place * 27 + 1)
            }
        }
    }

    enum WeavePose: Hashable, Sendable {
        case ribbons(Int)
        case rosette(String)
        case account(WeaveCurve)
        case level(Double)
        case knot
        case week(Double)
        case ground
        case life(lived: Double, median: Double)
        case current
    }

    struct WeaveThread: Sendable {
        var points: [CGPoint]
        var ink = 0.0
        var dye = 0.0
        var solid = 0.0...0.0
        var lit = 0.0...0.0
        var glow = 0.0
        var dot = 0.0
        var dotted = 0.0
    }

    struct Weave: Sendable {
        static let threads = 40
        static let samples = 181

        let pose: WeavePose
        let size: CGSize

        private var width: Double { size.width }
        private var height: Double { size.height }
        private var inset: Double { max(20, (width - 520) / 2) }

        func thread(_ index: Int) -> WeaveThread {
            switch pose {
            case .ribbons(let chosen): ribbon(index, chosen: chosen)
            case .rosette(let code): rosette(index, code: code)
            case .account(let curve): fabric(index, curve: curve)
            case .level(let level): water(index, level: level)
            case .knot: knot(index)
            case .week(let hours): hour(index, hours: hours)
            case .ground: ground(index)
            case .life(let lived, let median): decade(index, lived: lived, median: median)
            case .current: current(index)
            }
        }

        private func across(_ index: Int) -> Double { Double(index) / Double(Self.threads - 1) }

        private func curve(_ point: (Double) -> CGPoint) -> [CGPoint] {
            (0..<Self.samples).map { point(Double($0) / Double(Self.samples - 1)) }
        }

        private func ribbon(_ index: Int, chosen: Int) -> WeaveThread {
            let group = index / 10
            let side = Double(index % 10) / 9 - 0.5
            let phase = Double(group)
            let isChosen = group == chosen
            let resting = chosen < 0
            let order = Double((group - max(chosen, 0) + 4) % 4)
            let middle = resting ? 0.18 + 0.18 * phase : isChosen ? 0.4 : 0.66 + 0.085 * order
            let thickness = height * (resting ? 0.2 : isChosen ? 0.66 : 0.09)
            let sway = height * (resting ? 0.13 : isChosen ? 0.05 : 0.03)
            let points = curve { place in
                let twist = cos(.pi * (1.7 * place + 0.31 * phase + 0.1))
                let y = height * middle + sway * sin(.pi * (1.6 * place + 0.55 * phase)) + thickness * side * twist
                return CGPoint(x: width * (place * 1.08 - 0.04), y: y)
            }
            return WeaveThread(points: points, dye: resting ? 0.85 : isChosen ? 1 : 0.3)
        }

        private func rosette(_ index: Int, code: String) -> WeaveThread {
            let seeds = code.unicodeScalars.map { Int($0.value) - 64 }
            let blank = seeds.isEmpty
            let lobes = Double(4 + (seeds.first ?? 0) % 6)
            let petals = lobes * Double(lobes > 6 ? 2 : 3)
            let bow = blank ? 0 : [0.075, 0.045, 0.1][seeds[seeds.count / 2] % 3]
            let inner = index % 3 == 0 && !blank
            let phase = Double(index) / Double(Self.threads) * 2 * .pi
            let radius = min(width, height) * 0.49
            let points = curve { place in
                let angle = -2 * .pi * place - .pi / 2
                let turn = lobes * (angle + .pi / 2)
                let wave =
                    inner
                    ? 0.62 + 0.05 * cos(turn + .pi) + 0.055 * cos(petals / 2 * angle + phase * 3)
                    : 0.82 + bow * cos(turn) + (blank ? 0.16 : 0.1) * cos((blank ? 0 : petals) * angle + phase)
                return CGPoint(
                    x: width / 2 + radius * wave * cos(angle), y: height / 2 + radius * wave * sin(angle))
            }
            return WeaveThread(points: points, ink: blank ? 0.2 : 0, lit: 0...1, glow: blank ? 0 : inner ? 0.42 : 0.62)
        }

        private func fabric(_ index: Int, curve shape: WeaveCurve) -> WeaveThread {
            let part = 1 - across(index)
            let below = shape == .credit
            let base = height * (below ? 0.16 : 0.92)
            let points = curve { place in
                CGPoint(
                    x: width * (place * 1.04 - 0.02),
                    y: base - shape.height(place) * height * 0.8 * part - (below ? -1 : 1) * part * height * 0.02)
            }
            return WeaveThread(
                points: points, ink: 0.1 + 0.2 * part, lit: 0...1, glow: index == 0 ? 1 : index < 14 ? 0.2 : 0)
        }

        private func water(_ index: Int, level: Double) -> WeaveThread {
            let part = 1 - across(index)
            let points = curve { place in
                let ripple = 0.012 * level * sin(.pi * (2.2 * place + 1.3 * part)) * part
                return CGPoint(
                    x: width * (place * 1.04 - 0.02), y: height * (0.94 - part * (0.18 + 0.66 * level) - ripple))
            }
            let dense = min(height * (0.18 + 0.66 * level) / Double(Self.threads) / 3, 1)
            return WeaveThread(points: points, ink: (0.16 + 0.2 * part) * dense, lit: 0...1, glow: index == 0 ? 1 : 0)
        }

        private func knot(_ index: Int) -> WeaveThread {
            let side = across(index) - 0.5
            let points = curve { place in
                let away = abs(2 * place - 1)
                let open = pow(away, 1.7) * (place < 0.5 ? 1 : 1.06)
                return CGPoint(x: width * (place * 1.04 - 0.02), y: height * (0.5 + side * (open * 1.02 + 0.012)))
            }
            let middle = index == Self.threads / 2
            return WeaveThread(
                points: points, ink: 0.28, lit: 0...1, glow: middle ? 1 : abs(side) < 0.18 ? 0.35 : 0, dot: 0.5,
                dotted: middle ? 1 : 0)
        }

        private func hour(_ index: Int, hours: Double) -> WeaveThread {
            let order = Self.threads - 1 - index
            let gap = 1.1
            let step = height * 0.94 / (39 + 4 * gap)
            let y = height * 0.97 - step * (Double(order) + gap * Double(order / 8))
            let part = min(max(hours - Double(order), 0), 1)
            let points = curve { CGPoint(x: inset + (width - 2 * inset) * $0, y: y) }
            let isLast = part > 0 && hours <= Double(order + 1)
            return WeaveThread(points: points, ink: 0.24, lit: 0...part, glow: 1, dot: part, dotted: isLast ? 1 : 0)
        }

        private func ground(_ index: Int) -> WeaveThread {
            let depth = across(index)
            let y = height * (0.8 + 0.19 * pow(depth, 1.35))
            let points = curve { CGPoint(x: width * ($0 * 1.04 - 0.02), y: y) }
            return WeaveThread(points: points, ink: 0.42 * pow(1 - depth, 1.5) + 0.06)
        }

        private func decade(_ index: Int, lived: Double, median: Double) -> WeaveThread {
            let row = index / 4
            let start = Double(row) * 10
            let y = height * (Double(row) + 0.5) / 10 + (Double(index % 4) - 1.5) * height * 0.0135
            let points = curve { CGPoint(x: inset + (width - 2 * inset) * $0, y: y) }
            func part(_ year: Double) -> Double { min(max((year - start) / 10, 0), 1) }
            let now = part(lived)
            let end = max(part(median), now)
            return WeaveThread(points: points, ink: 0.16, solid: 0...now, lit: now...end, glow: median > lived ? 1 : 0)
        }

        private func current(_ index: Int) -> WeaveThread {
            let side = across(index) - 0.5
            let points = curve { place in
                let twist = cos(.pi * (1.45 * place + 0.06))
                let spread = 0.2 + 0.66 * twist * twist
                let sway = 0.1 * sin(.pi * (1.9 * place - 0.25))
                return CGPoint(
                    x: width * (place * 1.08 - 0.04),
                    y: height * (0.5 + sway + side * spread))
            }
            return WeaveThread(points: points, ink: 0.26, lit: 0...1, glow: index % 10 == 5 ? 1 : 0.16)
        }

        static func point(_ points: [CGPoint], at place: Double) -> CGPoint {
            guard points.count > 1 else { return points.first ?? .zero }
            let spot = min(max(place, 0), 1) * Double(points.count - 1)
            let index = min(Int(spot), points.count - 2)
            let part = spot - Double(index)
            let (from, to) = (points[index], points[index + 1])
            return CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part)
        }

        static func path(_ points: [CGPoint]) -> CGPath {
            let path = CGMutablePath()
            guard let first = points.first, points.count > 2 else { return path }
            path.move(to: first)
            for index in 1..<(points.count - 1) {
                let next = points[index + 1]
                let end =
                    index == points.count - 2
                    ? next : CGPoint(x: (points[index].x + next.x) / 2, y: (points[index].y + next.y) / 2)
                path.addQuadCurve(to: end, control: points[index])
            }
            return path
        }
    }
#endif
