#if os(iOS)
    import SwiftUI

    extension Path {
        static func oceaniaCrown(_ center: CGPoint, _ size: CGSize, lobes: Int, turn: Double = 0) -> Path {
            func rim(_ index: Int, _ part: Double, _ push: Double) -> CGPoint {
                let sway = 1 + 0.08 * sin(Double(index % lobes) * 2.4 + turn * 3)
                let angle = (Double(index % lobes) + part) * 2 * .pi / Double(lobes) + turn
                return CGPoint(
                    x: center.x + cos(angle) * size.width / 2 * sway * push,
                    y: center.y + sin(angle) * size.height / 2 * sway * push)
            }
            return Path { path in
                path.move(to: rim(0, 0, 0.94))
                for index in 0..<lobes {
                    path.addQuadCurve(to: rim(index + 1, 0, 0.94), control: rim(index, 0.5, 1.24))
                }
                path.closeSubpath()
            }
        }

        static func oceaniaMound(_ span: ClosedRange<Double>, base: Double, height: Double, phase: Int) -> Path {
            let widths = [0.9, 1.3, 0.8, 1.15, 1.0], lifts = [0.74, 1.0, 0.66, 0.92, 0.8]
            return Path { path in
                var left = span.lowerBound, index = phase
                path.move(to: CGPoint(x: left, y: base))
                while left < span.upperBound - 0.5 {
                    let near = min((left - span.lowerBound) / height + 0.55, 1)
                    let far = min((span.upperBound - left) / height + 0.2, 1)
                    let lift = height * lifts[index % 5] * min(near, far)
                    let right = min(left + height * widths[index % 5] * 0.9, span.upperBound)
                    path.addQuadCurve(
                        to: CGPoint(x: right, y: right < span.upperBound ? base - lift * 0.52 : base),
                        control: CGPoint(x: (left + right) / 2 - height * 0.06, y: base - lift * 1.42))
                    left = right
                    index += 1
                }
                path.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func oceaniaPalm(_ foot: CGPoint, height: Double, lean: Double = 4, _ ink: NativeCountryInk) {
            let crown = CGPoint(x: foot.x + lean, y: foot.y - height), girth = 0.8 + height * 0.013
            let bend = foot.x - lean * 0.12
            oceania(
                ink.oceaniaHusk, [foot.x - girth * 1.3, foot.y],
                [bend - girth * 0.7, foot.y - height * 0.6, crown.x - 0.7, crown.y], [crown.x + 0.7, crown.y],
                [bend + girth * 0.7, foot.y - height * 0.56, foot.x + girth * 1.3, foot.y])
            oceaniaLine(
                ink.oceaniaThatch, 0.7, [foot.x - girth * 0.6, foot.y - 1],
                [bend - girth * 0.2, foot.y - height * 0.6, crown.x - 0.2, crown.y + 1])
            let reach = max(height * 0.36, 7.5)
            for way in [[-0.62, -0.5, 0.34], [0.5, -0.62, 0.3], [-0.2, 0.92, 0.2], [0.98, 0.5, 0.5]] {
                fill(oceaniaFrond(crown, reach, way), with: .color(ink.oceaniaForest))
            }
            for way in [
                [-1.02, 0.02, 0.44], [1.0, -0.08, 0.44], [-0.88, 0.56, 0.5], [0.62, 0.8, 0.44], [-0.34, -0.62, 0.36],
            ] {
                fill(oceaniaFrond(crown, reach, way), with: .color(ink.leaf))
            }
            guard reach > 10 else { return }
            for offset in [-1.4, 0.4, 1.9] {
                disc(CGPoint(x: crown.x + offset, y: crown.y + 1.6 + abs(offset) * 0.3), 1.2, ink.oceaniaThatch)
            }
        }

        private func oceaniaFrond(_ crown: CGPoint, _ reach: Double, _ way: [Double]) -> Path {
            let tip = CGPoint(x: crown.x + way[0] * reach, y: crown.y + way[1] * reach)
            let bow = CGPoint(x: crown.x + way[0] * reach * 0.52, y: crown.y + (way[1] * 0.42 - way[2]) * reach)
            func spine(_ part: Double) -> CGPoint {
                let rest = 1 - part
                return CGPoint(
                    x: rest * rest * crown.x + 2 * rest * part * bow.x + part * part * tip.x,
                    y: rest * rest * crown.y + 2 * rest * part * bow.y + part * part * tip.y)
            }
            let steps = reach > 13 ? 6 : 4
            return Path { path in
                path.move(to: crown)
                path.addQuadCurve(to: tip, control: bow)
                for step in stride(from: steps - 1, to: 0, by: -1) {
                    let part = Double(step) / Double(steps), tooth = spine(part + 0.05), notch = spine(part - 0.07)
                    let drop = reach * 0.25 * sin(part * .pi * 0.86 + 0.2)
                    path.addLine(to: CGPoint(x: tooth.x + way[0] * reach * 0.05, y: tooth.y + drop))
                    path.addLine(to: CGPoint(x: notch.x, y: notch.y + reach * 0.07))
                }
                path.closeSubpath()
            }
        }

        func oceaniaTree(_ foot: CGPoint, _ size: CGSize, _ ink: NativeCountryInk) {
            let heart = CGPoint(x: foot.x, y: foot.y - size.height * 0.66), girth = size.height * 0.035 + 0.5
            oceania(
                ink.oceaniaHusk, [foot.x - girth * 1.5, foot.y], [foot.x - girth * 0.6, heart.y],
                [foot.x + girth * 0.6, heart.y], [foot.x + girth * 1.5, foot.y])
            for side in [-1.0, 1.0] {
                oceaniaLine(
                    ink.oceaniaHusk, max(girth * 0.9, 0.8), [foot.x, foot.y - size.height * 0.22],
                    [foot.x + side * size.width * 0.24, heart.y])
            }
            let crown = CGSize(width: size.width, height: size.height * 0.68)
            fill(.oceaniaCrown(heart, crown, lobes: 11), with: .color(ink.oceaniaForest))
            fill(
                .oceaniaCrown(
                    CGPoint(x: heart.x - crown.width * 0.07, y: heart.y - crown.height * 0.12),
                    CGSize(width: crown.width * 0.8, height: crown.height * 0.7), lobes: 9, turn: 0.4),
                with: .color(ink.leaf))
            guard size.width > 15 else { return }
            for (across, down, share) in [(-0.2, -0.24, 0.26), (0.12, -0.18, 0.2), (-0.06, 0.02, 0.2)] {
                fill(
                    .oceaniaCrown(
                        CGPoint(x: heart.x + crown.width * across, y: heart.y + crown.height * down),
                        CGSize(width: crown.width * share, height: crown.height * share * 0.62), lobes: 6),
                    with: .color(ink.oceaniaMeadow))
            }
        }

        func oceaniaCanopy(_ places: [[Double]], _ ink: NativeCountryInk) {
            for (index, place) in places.enumerated() {
                fill(
                    .oceaniaCrown(
                        CGPoint(x: place[0], y: place[1]), CGSize(width: place[2], height: place[2] * 0.74),
                        lobes: 8, turn: Double(index)), with: .color(ink.oceaniaForest))
            }
            for (index, place) in places.enumerated() {
                fill(
                    .oceaniaCrown(
                        CGPoint(x: place[0] - place[2] * 0.08, y: place[1] - place[2] * 0.12),
                        CGSize(width: place[2] * 0.74, height: place[2] * 0.42), lobes: 7, turn: Double(index) * 1.7),
                    with: .color(ink.leaf))
            }
        }

        func oceaniaThicket(_ span: ClosedRange<Double>, base: Double, height: Double, _ ink: NativeCountryInk) {
            fill(.oceaniaMound(span, base: base, height: height, phase: 0), with: .color(ink.leaf))
            let inset = (span.lowerBound + height * 0.35)...max(span.upperBound, span.lowerBound + height * 0.36)
            fill(.oceaniaMound(inset, base: base, height: height * 0.6, phase: 2), with: .color(ink.oceaniaForest))
        }

        func oceaniaBlades(_ foot: CGPoint, height: Double, spread: Double, count: Int, _ color: Color) {
            for index in 0..<count {
                let part = count > 1 ? Double(index) / Double(count - 1) * 2 - 1 : 0
                let tip = CGPoint(
                    x: foot.x + part * spread, y: foot.y - height * (1 - 0.34 * abs(part) - 0.1 * Double(index % 2)))
                let half = max(height * 0.045, 0.6)
                oceania(
                    color, [foot.x + part * 1.4 - half, foot.y],
                    [foot.x + part * spread * 0.3 - half, foot.y - height * 0.7, tip.x, tip.y],
                    [foot.x + part * spread * 0.3 + half, foot.y - height * 0.5, foot.x + part * 1.4 + half, foot.y])
            }
        }

        func oceaniaPandanus(_ foot: CGPoint, height: Double, _ ink: NativeCountryInk) {
            let fork = foot.y - height * 0.48, root = foot.y - height * 0.26
            for side in [-0.17, -0.08, 0.08, 0.17] {
                oceaniaLine(ink.oceaniaHusk, 0.9, [foot.x, root], [foot.x + side * height, foot.y])
            }
            oceaniaLine(ink.oceaniaHusk, 1.8, [foot.x, foot.y - height * 0.2], [foot.x, fork])
            for (across, lift) in [(-0.27, 0.7), (0.28, 0.74), (0.02, 0.9)] {
                let crown = CGPoint(x: foot.x + across * height, y: foot.y - height * lift), reach = height * 0.28
                oceaniaLine(ink.oceaniaHusk, 1.4, [foot.x, fork], [crown.x, crown.y])
                for ray in 0..<9 {
                    let angle = Double.pi * (0.86 + Double(ray) * 0.16)
                    let tip = CGPoint(x: crown.x + cos(angle) * reach, y: crown.y + sin(angle) * reach * 0.62 + 2)
                    let bow = CGPoint(
                        x: crown.x + cos(angle) * reach * 0.6, y: crown.y + sin(angle) * reach - reach * 0.2)
                    oceania(
                        ray % 2 == 0 ? ink.leaf : ink.oceaniaForest, [crown.x - 0.9, crown.y + 0.6],
                        [bow.x, bow.y, tip.x, tip.y], [bow.x, bow.y + 2, crown.x + 0.9, crown.y + 0.6])
                }
            }
        }
    }
#endif
