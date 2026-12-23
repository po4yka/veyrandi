#if os(iOS)
    import SwiftUI

    enum NativeBritainScene {
        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.4) }

        static let palace: NativeCountryDrawing = { context, ink in
            context.cloud(66, 40, width: 24, ink)
            victoria(context, ink)
            central(context, ink)
            let wall = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeShape(ink.slope, [(136, 86), (139, 79), (220, 79), (220, 86)])
            context.westernEuropeBars(wall, [[131, 85, 89, 30]])
            context.westernEuropeBattlement(CGRect(x: 131, y: 83, width: 89, height: 2.4), count: 20, wall)
            context.westernEuropeBars(dark, [[134, 88, 86, 1], [134, 99, 86, 1.2]])
            for index in 0..<8 {
                let left = 138 + Double(index) * 10.6
                context.westernEuropeLancets(ink.deep, [[left, 90, 2.2, 8], [left + 3.4, 90, 2.2, 8]])
                context.westernEuropeBars(ink.deep, [[left, 102, 2.2, 7], [left + 3.4, 102, 2.2, 7]])
                context.westernEuropeBars(dark, [[left + 7, 82, 2, 33]])
                context.westernEuropeShape(dark, [(left + 6.4, 82.4), (left + 8, 75.6), (left + 9.6, 82.4)])
            }
        }

        static func victoria(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeTower(CGRect(x: 191, y: 34, width: 22, height: 54), light: wall, shade: dark)
            for left in [189.6, 210.6] {
                let color = left < 200 ? wall : dark
                context.westernEuropeBars(color, [[left, 29, 4, 58]])
                context.westernEuropeShape(ink.slope, [(left - 0.8, 29.4), (left + 2, 22), (left + 4.8, 29.4)])
            }
            context.westernEuropeBattlement(CGRect(x: 194, y: 31.4, width: 16, height: 3), count: 4, wall)
            context.westernEuropeLancets(
                ink.deep,
                [
                    [195.6, 39, 3, 16], [200.6, 39, 3, 16], [205.6, 39, 3, 16], [195.6, 61, 3, 14], [200.6, 61, 3, 14],
                    [205.6, 61, 3, 14],
                ])
            context.westernEuropeBars(ink.haze, [[190, 57, 24, 1.2], [190, 36, 24, 1]])
        }

        static func central(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeShapes([
                (wall, [(160, 84), (161, 62), (167, 62), (167, 84)]),
                (dark, [(167, 84), (167, 62), (173, 62), (174, 84)]),
                (wall, [(161.6, 62), (163.4, 52), (167, 52), (167, 62)]),
                (dark, [(167, 62), (167, 52), (170.6, 52), (172.4, 62)]),
                (wall, [(163.2, 52.4), (167, 33), (167, 52.4)]), (dark, [(167, 52.4), (167, 33), (170.8, 52.4)]),
            ])
            context.westernEuropeLancets(
                ink.deep, [[162.6, 65, 2.4, 12], [165.9, 65, 2.4, 12], [169.4, 65, 2.4, 12], [165.8, 54, 2.4, 6]])
            for left in [160.4, 173.6] {
                context.westernEuropeShape(
                    dark, [(left - 1.6, 63), (left, 55), (left + 1.6, 63), (left + 1.6, 67), (left - 1.6, 67)])
            }
        }

        static let tower: NativeCountryDrawing = { context, ink in
            let local = context.westernEuropeScaled(0.944, about: CGPoint(x: 122, y: 107))
            shaft(local, ink)
            clock(local, ink)
            spire(local, ink)
        }

        static func shaft(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(
                CGRect(x: 112, y: 58, width: 21, height: 58), light: ink.westernEuropeSand, shade: shade(ink))
            context.westernEuropeBars(
                ink.haze, [[111, 113, 23, 3], [112, 70, 21, 1], [112, 84, 21, 1], [112, 98, 21, 1]])
            for left in [115.2, 118.8, 122.4, 126.0, 129.4] {
                for top in [60.4, 73.0, 87.0, 101.0] {
                    context.westernEuropeLancets(ink.deep.mix(with: ink.mid, by: 0.4), [[left, top, 1.4, 9]])
                }
            }
            context.westernEuropeBars(ink.westernEuropeSand, [[111, 58, 2.2, 57]])
            context.westernEuropeBars(shade(ink), [[131.8, 58, 2.2, 57]])
        }
    }
#endif
