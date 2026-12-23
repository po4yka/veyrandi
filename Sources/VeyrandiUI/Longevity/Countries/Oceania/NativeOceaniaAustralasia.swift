#if os(iOS)
    import SwiftUI

    enum NativeAustraliaScene {
        static let shore: NativeCountryDrawing = { context, ink in
            context.cloud(164, 12, width: 38, ink)
            context.oceania(
                ink.slope, [58, 132], [70, 104], [96, 92, 120, 96], [160, 86, 192, 94], [206, 90, 220, 92], [220, 132])
            for (left, top) in [(92.0, 101.0), (108.0, 98.0), (126.0, 100.0), (150.0, 98.0), (168.0, 101.0)] {
                let house = CGRect(x: left, y: top, width: 11, height: 14)
                context.wall(house, ink)
                context.gable(house, height: 5, ink.roof)
                context.windows(CGRect(x: left + 1, y: top + 2, width: 9, height: 6), columns: 2, rows: 1, ink.ridge)
            }
            for center in [87.0, 122.0, 143.0, 184.0] {
                context.tree(center, base: 113, height: 16, ink)
            }
            context.oceania(ink.ridge, [32, 132], [44, 108], [56, 102, 72, 104], [82, 132])
            context.oceaniaBush(42...60, base: 108, size: 9, ink.leaf)
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [24, 132], [30, 114, 44, 111], [220, 111], [220, 132])
            var upper: [[Double]] = [], lower: [[Double]] = []
            for index in 0...14 {
                let place = 72 + 136 * Double(index) / 14, rise = 1 - pow((place - 140) / 68, 2)
                upper.append([place, 72 - 38 * rise])
                lower.append([place, 110 - 64 * rise])
            }
            for index in 0...14 {
                context.oceaniaLine(ink.ridge, 0.9, upper[index], lower[index])
                if index < 7 { context.oceaniaLine(ink.ridge, 0.9, upper[index], lower[index + 1]) }
                if index > 7 { context.oceaniaLine(ink.ridge, 0.9, upper[index], lower[index - 1]) }
                if lower[index][1] < 84 { context.oceaniaLine(ink.ridge, 0.7, lower[index], [lower[index][0], 86]) }
            }
            for chord in [upper, lower] {
                context.stroke(
                    .oceania(chord), with: .color(ink.ridge), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
            }
            context.fill(.box(48, 85, 172, 3.4), with: .color(ink.ridge))
            context.fill(.box(48, 82, 172, 0.8), with: .color(ink.ridge))
            for left in [48.0, 53.0] { context.fill(.box(left, 88, 2.4, 25), with: .color(ink.slope)) }
            for left in [57.0, 205.0] {
                context.wall(CGRect(x: left, y: 88, width: 18, height: 25), ink)
                context.wall(CGRect(x: left + 3, y: 56, width: 12, height: 30), ink)
                context.fill(.box(left + 2, 54, 14, 2.6), with: .color(ink.pale))
                context.fill(.box(left - 1, 85, 20, 3.4), with: .color(ink.slope))
                context.fill(.box(left + 5, 62, 2.4, 12), with: .color(ink.ridge))
                context.arches(CGRect(x: left + 2, y: 94, width: 10, height: 19), count: 1, ink.ridge)
            }
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.oceaniaWaves(
                ink, [48, 118, 16], [104, 115, 18], [150, 121, 14], [188, 117, 18], [118, 126, 12])
            context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 42 + 108 * travel
            context.fill(
                .polygon([(left, 117), (left + 48, 117), (left + 43, 126), (left + 5, 126)]), with: .color(ink.leaf))
            context.fill(.box(left + 1, 118.6, 46, 1.3), with: .color(ink.pale))
            context.fill(.box(left + 5, 110, 38, 7), with: .color(ink.pale))
            context.windows(CGRect(x: left + 6, y: 111, width: 36, height: 5.4), columns: 9, rows: 1, ink.deep)
            context.fill(.box(left + 3, 108.6, 42, 1.6), with: .color(ink.leaf))
            context.fill(.box(left + 11, 103, 26, 5.6), with: .color(ink.pale))
            context.windows(CGRect(x: left + 12, y: 103.6, width: 24, height: 4.4), columns: 6, rows: 1, ink.deep)
            context.fill(.box(left + 9, 101.6, 30, 1.6), with: .color(ink.accent))
            context.fill(.box(left + 21, 95, 6, 6.8), with: .color(ink.accent))
            context.fill(.box(left + 21, 95, 6, 1.8), with: .color(ink.deep))
        }
    }

    enum NativeNewZealandScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [40, 132], [58, 100], [68, 88], [76, 92], [92, 70], [104, 78], [120, 62], [150, 90],
                [150, 132])
            context.oceania(
                ink.slope, [80, 132], [94, 98], [104, 78], [111, 70], [118, 54], [127, 36], [133, 18], [139, 9],
                [146, 18], [152, 31], [161, 38], [167, 51], [178, 57], [188, 71], [204, 80], [220, 92], [220, 132])
            context.oceania(
                ink.mid, [139, 9], [146, 18], [152, 31], [161, 38], [167, 51], [178, 57], [188, 71], [204, 80],
                [220, 92], [220, 132], [124, 132], [132, 104], [126, 86], [138, 66], [131, 50], [140, 32])
            context.oceania(
                ink.pale, [133, 18], [139, 9], [140, 32], [135, 42], [131, 36], [126, 48], [122, 45], [127, 36])
            context.oceania(
                ink.haze, [139, 9], [146, 18], [152, 31], [161, 38], [164, 45], [157, 44], [153, 51], [147, 40],
                [142, 47], [135, 42], [140, 32])
            context.oceania(
                ink.ridge, [150, 132], [158, 96], [152, 80], [166, 62], [176, 84], [170, 104], [184, 132])
        }

        static let fiord: NativeCountryDrawing = { context, ink in
            context.oceaniaBush(76...184, base: 112, size: 8, ink.oceaniaForest)
            context.oceania(
                ink.ridge, [164, 132], [174, 100], [180, 88], [184, 66], [194, 52], [206, 46], [220, 40], [220, 132])
            context.oceania(
                ink.mid, [184, 66], [194, 52], [206, 46], [204, 62], [196, 74], [198, 92], [188, 112], [180, 88])
            context.oceania(
                ink.pale, [189, 60], [192, 56], [192, 76], [195, 80], [195, 114], [187, 114], [190, 82], [188, 78])
            context.oceaniaBush(172...220, base: 113, size: 10, ink.leaf)
            context.oceania(ink.mid, [22, 132], [30, 114, 46, 111], [220, 111], [220, 132])
            context.oceaniaWaves(ink, [52, 116, 18], [98, 114.5, 24], [84, 122, 14], [140, 118, 16])
        }

        static let bank: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaForest, [140, 132], [160, 121, 184, 119], [204, 115, 220, 116], [220, 132])
            fern(context, ink, center: 166, base: 123, height: 30)
            context.oceaniaLine(ink.deep, 2.2, [212, 120], [211, 98], [206, 84])
            context.oceaniaLine(ink.deep, 1.8, [211, 98], [216, 80])
            for crown in [CGPoint(x: 206, y: 82), CGPoint(x: 216, y: 77)] {
                for ray in 0..<13 {
                    let angle = Double.pi * (0.84 + Double(ray) * 0.11)
                    context.oceania(
                        ink.leaf, [crown.x - 1.2, crown.y + 1], [crown.x + cos(angle) * 11, crown.y + sin(angle) * 11],
                        [crown.x + 1.2, crown.y + 1])
                }
            }
            context.oceaniaBush(150...220, base: 131, size: 5, ink.leaf)
            context.ground(ink)
        }

        private static func fern(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, height: Double
        ) {
            let top = base - height
            context.oceaniaLine(ink.deep, 2.4, [center, base], [center, top + 3])
            for (reach, drop) in [(-16.0, 5.0), (-13.0, -2.0), (-7.0, -6.0), (7.0, -6.0), (13.0, -2.0), (16.0, 5.0)] {
                context.oceania(
                    ink.leaf, [center, top + 4],
                    [center + reach * 0.55, top - 8 + drop * 0.4, center + reach, top + drop],
                    [center + reach * 0.5, top + 1 + drop * 0.5, center, top + 4])
            }
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 40 + 70 * travel, y: 125))
        }
    }
#endif
