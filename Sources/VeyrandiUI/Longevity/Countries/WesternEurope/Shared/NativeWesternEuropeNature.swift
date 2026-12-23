#if os(iOS)
    import SwiftUI

    struct NativeWesternEuropeLeg {
        let hip: CGPoint
        let phase: Double
        let knee: Double
        var width = 2.6
        var cycle = 17.0
        var lift = 3.4

        func foot(walked: Double) -> CGPoint {
            let turn = walked / cycle + phase, part = turn - turn.rounded(.down)
            guard part > 0.6 else { return CGPoint(x: hip.x + (0.3 - part) * cycle, y: 0) }
            let swing = (part - 0.6) / 0.4, ease = swing * swing * (3 - 2 * swing)
            return CGPoint(x: hip.x + (ease * 0.6 - 0.3) * cycle, y: -lift * sin(.pi * swing))
        }
    }

    extension GraphicsContext {
        func westernEuropeLeg(_ leg: NativeWesternEuropeLeg, walked: Double, _ color: Color, hoof: Color) {
            let foot = leg.foot(walked: walked), hip = leg.hip, half = leg.width / 2
            let joint = CGPoint(
                x: (hip.x + foot.x) / 2 + leg.knee * (1 - foot.y / leg.lift * 0.9),
                y: hip.y * 0.5 + foot.y * 0.62)
            westernEuropeShape(
                color,
                [
                    (hip.x - half * 1.7, hip.y), (hip.x + half * 1.7, hip.y), (joint.x + half, joint.y),
                    (joint.x - half, joint.y),
                ])
            westernEuropeLine(color, leg.width, [(joint.x, joint.y), (foot.x, foot.y - 1.8)])
            westernEuropeShape(
                hoof,
                [
                    (foot.x - half, foot.y - 1.7), (foot.x + half, foot.y - 1.7), (foot.x + half + 0.7, foot.y),
                    (foot.x - half, foot.y),
                ])
        }

        func westernEuropeTree(_ foot: CGPoint, height: Double, _ ink: NativeCountryInk) {
            let shade = ink.westernEuropeForest
            westernEuropeShape(
                ink.westernEuropeTar,
                [
                    (foot.x - height * 0.05, foot.y), (foot.x - height * 0.028, foot.y - height * 0.46),
                    (foot.x + height * 0.028, foot.y - height * 0.46), (foot.x + height * 0.05, foot.y),
                ])
            for (color, lobes) in [
                (shade, [(-0.17, 0.44, 0.16), (0.19, 0.46, 0.18), (0.06, 0.6, 0.26), (0.12, 0.8, 0.17)]),
                (ink.leaf, [(-0.2, 0.5, 0.14), (-0.04, 0.6, 0.23), (0.12, 0.54, 0.12), (0.0, 0.8, 0.16)]),
            ] {
                for (side, rise, size) in lobes {
                    disc(CGPoint(x: foot.x + side * height, y: foot.y - rise * height), size * height, color)
                }
            }
        }

        func westernEuropeSpruce(_ foot: CGPoint, height: Double, _ ink: NativeCountryInk) {
            fill(.box(foot.x - 0.8, foot.y - height * 0.16, 1.6, height * 0.16), with: .color(ink.westernEuropeTar))
            for (side, color) in [(-1.0, ink.leaf), (1.0, ink.westernEuropeForest)] {
                var edge: [(Double, Double)] = [(foot.x, foot.y - height)]
                for tier in 1...4 {
                    let part = Double(tier) / 4, drop = foot.y - height + height * 0.86 * part
                    edge.append((foot.x + side * height * (0.06 + 0.17 * part), drop))
                    if tier < 4 { edge.append((foot.x + side * height * (0.02 + 0.1 * part), drop - height * 0.03)) }
                }
                edge.append((foot.x, foot.y - height * 0.11))
                westernEuropeShape(color, edge)
            }
        }

        func westernEuropeCypress(_ foot: CGPoint, height: Double, _ ink: NativeCountryInk) {
            westernEuropeCurve(
                ink.leaf,
                [
                    (foot.x, foot.y - height), (foot.x + height * 0.1, foot.y - height * 0.5),
                    (foot.x + height * 0.09, foot.y - height * 0.08), (foot.x, foot.y),
                    (foot.x - height * 0.09, foot.y - height * 0.08), (foot.x - height * 0.1, foot.y - height * 0.5),
                ])
            westernEuropeCurve(
                ink.westernEuropeForest,
                [
                    (foot.x + height * 0.01, foot.y - height * 0.97), (foot.x + height * 0.1, foot.y - height * 0.5),
                    (foot.x + height * 0.09, foot.y - height * 0.08), (foot.x + height * 0.01, foot.y),
                    (foot.x + height * 0.035, foot.y - height * 0.45),
                ])
        }

        func westernEuropeBush(_ foot: CGPoint, width: Double, bloom: Color?, _ ink: NativeCountryInk) {
            for (color, lobes) in [
                (ink.westernEuropeForest, [(-0.3, 0.16, 0.2), (0.02, 0.24, 0.26), (0.32, 0.15, 0.19)]),
                (ink.leaf.mix(with: ink.deep, by: 0.12), [(-0.32, 0.2, 0.14), (-0.06, 0.3, 0.17), (0.28, 0.2, 0.12)]),
            ] {
                for (side, rise, size) in lobes {
                    disc(CGPoint(x: foot.x + side * width, y: foot.y - rise * width), size * width, color)
                }
            }
            fill(.box(foot.x - width * 0.46, foot.y - 1, width * 0.92, 1), with: .color(ink.westernEuropeForest))
            guard let bloom else { return }
            for (side, rise) in [(-0.4, 0.2), (-0.24, 0.32), (-0.02, 0.42), (0.1, 0.22), (0.3, 0.3), (-0.18, 0.1)] {
                disc(CGPoint(x: foot.x + side * width, y: foot.y - rise * width), 0.9, bloom)
            }
        }

        func westernEuropeRock(_ frame: CGRect, light: Color, shade: Color) {
            let points: [(Double, Double)] = [
                (0, 1), (0.08, 0.52), (0.26, 0.3), (0.38, 0), (0.62, 0.1), (0.8, 0.42), (0.94, 0.56), (1, 1),
            ]
            let facet: [(Double, Double)] = [
                (0.38, 0), (0.62, 0.1), (0.8, 0.42), (0.94, 0.56), (1, 1), (0.56, 1), (0.64, 0.66), (0.5, 0.4),
            ]
            for (color, outline) in [(light, points), (shade, facet)] {
                westernEuropeShape(
                    color, outline.map { (frame.minX + $0.0 * frame.width, frame.minY + $0.1 * frame.height) })
            }
        }

        func westernEuropeWheel(_ center: CGPoint, radius: Double, turn: Double, tyre: Color, spoke: Color) {
            disc(center, radius, tyre)
            disc(center, radius * 0.7, spoke)
            for index in 0..<3 {
                let angle = turn + Double(index) * .pi / 3
                let reach = CGPoint(x: cos(angle) * radius * 0.7, y: sin(angle) * radius * 0.7)
                westernEuropeLine(
                    tyre, 0.8, [(center.x - reach.x, center.y - reach.y), (center.x + reach.x, center.y + reach.y)])
            }
        }
    }
#endif
