#if os(iOS)
    import SwiftUI

    enum NativeIsraelScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 90, y: 82), radius: 17, ink)
            context.middleEastPaint([(ink.mid, [(34, 132), (52, 97), (220, 97), (220, 132)])])
            context.middleEastBoxes(ink.pale, [[70, 100, 12, 0.9], [92, 102, 10, 0.9], [116, 100, 10, 0.9]])
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            let steps = [1, 0.82, 0.694, 0.602, 0.532, 0.476, 0.431, 0.394, 0.362, 0.336]
            let far = 24 + 206 * 0.3
            var wall = Path.polygon([
                (230, 24), (212, 31), (200, 30.4), (far + 8, 77.6), (far + 3, 81), (far, 92), (far - 3, 110),
                (230, 124),
            ])
            var jambs = Path()
            for (near, next) in zip(steps, steps.dropFirst()) {
                let right = 24 + 206 * near, left = 24 + 206 * next, wide = right - left
                let scale = (near + next) / 2, top = 104 - 50 * scale
                let opening = Path.middleEastArch(
                    [left + wide * 0.2, top, wide * 0.64, 134 - top], rise: wide * 0.36)
                wall.addPath(opening)
                jambs.addPath(
                    opening.subtracting(opening.offsetBy(dx: wide * 0.17, dy: 0)))
            }
            context.fill(jambs, with: .color(ink.ridge))
            context.fill(wall, with: .color(ink.pale), style: FillStyle(eoFill: true))
            context.middleEastPaint([
                (ink.stone, [(230, 33), (far + 5, 80), (far + 5, 81), (230, 35.6)]),
                (ink.stone, [(230, 46), (far + 3, 84.4), (far + 3, 85), (230, 48)]),
            ])
            for (near, next) in zip(steps, steps.dropFirst()).prefix(6) {
                let left = 24 + 206 * next, wide = 206 * (near - next)
                context.middleEastBoxes(
                    ink.stone,
                    [
                        [left - wide * 0.02, 104 - 22 * next, wide * 0.16, 6 * next],
                        [left + wide * 0.06, 104 - 7 * next, wide * 0.13, 5 * next],
                    ])
                context.middleEastBoxes(ink.slope, [[left - wide * 0.04, 104 + 3 * next, wide * 0.15, 5 * next]])
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.stone, [(20, 136), (48, 116), (84, 108), (130, 112), (180, 116), (230, 119), (240, 136)]),
                (ink.slope, [(70, 136), (120, 124), (170, 122), (230, 126), (240, 136)]),
            ])
            for (center, width) in [(106.0, 8.0), (152.0, 11.0), (163.0, 8.0), (208.0, 15.0)] {
                for lean in [-0.5, -0.24, 0, 0.24, 0.5] {
                    context.middleEastLine(
                        ink.leaf, 1.3,
                        [(center + lean * 4, 129), (center + lean * width, 129 - width * (0.9 - abs(lean) * 0.6))])
                }
            }
            context.ground(ink)
        }

        static func hoopoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastBirds.hoopoe(
                context.middleEastPlaced(
                    36 + 78 * travel, 96 - 56 * sin(travel * .pi / 2) - 3 * sin(travel * 9), scale: 1.15), ink,
                flap: 0.3 + 0.75 * cos((1 - travel) * .pi * 10))
        }
    }

    enum NativeLebanonScene {
        static let corniche: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.slope, [(150, 132), (164, 104), (170, 84), (178, 72), (184, 62), (220, 58), (220, 132)]),
                (ink.mid, [(196, 61), (220, 58), (220, 132), (184, 132), (192, 104), (188, 84)]),
            ])
            context.cypress(184, base: 64, height: 24, ink)
            for (left, top, width) in [(187.0, 40.0, 18.0), (207, 30, 18)] {
                context.wall(CGRect(x: left, y: top, width: width, height: 64 - top), ink)
                context.hip(CGRect(x: left, y: top, width: width, height: 10), height: 7, ink.roof)
                for floor in 0..<Int((64 - top) / 12) {
                    context.middleEastArches(
                        ink.deep, [left + 3, top + 3 + Double(floor) * 12, width - 6, 7.4], count: 3, rise: 0.8)
                    context.middleEastBoxes(ink.ridge, [[left + 1.6, top + 11 + Double(floor) * 12, width - 3.2, 1]])
                }
            }
        }

        static let rocks: NativeCountryDrawing = { context, ink in
            let outline: [(Double, Double)] = [
                (78, 122), (81, 104), (79, 88), (82, 72), (80, 56), (86, 44), (98, 37), (116, 34), (132, 37), (142, 46),
                (145, 62), (143, 80), (147, 98), (148, 122),
            ]
            let opening = Path.middleEastSmooth([
                (99, 126), (100, 108), (99, 96), (104, 86), (113, 82), (122, 86), (126, 97), (125, 110), (127, 126),
            ])
            var rock = Path.polygon(outline)
            context.fill(opening.subtracting(opening.offsetBy(dx: 5, dy: 0)), with: .color(ink.ridge))
            rock.addPath(opening)
            context.fill(rock, with: .color(ink.pale), style: FillStyle(eoFill: true))
            context.middleEastPaint([
                (
                    ink.stone,
                    [
                        (128, 36), (132, 37), (142, 46), (145, 62), (143, 80), (147, 98), (148, 122), (133, 122),
                        (132, 98), (128, 82), (133, 62),
                    ]
                ),
                (ink.stone, [(80, 60), (128, 57), (128, 59.4), (80.6, 63)]),
                (ink.stone, [(81.6, 74), (122, 71), (122, 72.8), (81, 76.4)]),
                (ink.slope, [(88, 48), (108, 45.6), (108, 47.2), (87, 50)]),
                (ink.slope, [(80.2, 114), (99, 114), (99, 122), (79, 122)]),
                (ink.slope, [(127, 114), (147.2, 114), (148, 122), (127, 122)]),
                (ink.stone, [(80.4, 88), (99, 86.6), (97, 89), (80, 90.6)]),
                (ink.pale, [(155, 122), (157, 102), (155, 88), (160, 74), (166, 68), (171, 78), (172, 122)]),
                (ink.stone, [(166, 68), (171, 78), (173, 96), (177, 122), (166, 122), (167, 96), (164, 82)]),
                (ink.slope, [(156, 94), (167, 92), (167, 94), (156, 96)]),
            ])
            context.middleEastMold([
                (
                    ink.leaf,
                    [(84, 46), (92, 37), (104, 34), (118, 30), (132, 34), (142, 45), (130, 42), (112, 41), (98, 44)]
                )
            ])
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 34, ink)
            context.middleEastBoxes(ink.pale, [[76, 109, 25, 1.6], [124, 109, 27, 1.6], [152, 109, 28, 1.6]])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 42 + 104 * travel, y: 127))
        }
    }
#endif
