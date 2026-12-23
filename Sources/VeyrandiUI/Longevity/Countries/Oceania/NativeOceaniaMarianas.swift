#if os(iOS)
    import SwiftUI

    enum NativeGuamScene {
        static let bay: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [58, 108], [84, 78], [98, 66], [112, 60], [126, 68], [142, 54], [164, 40], [182, 48],
                [200, 38],
                [222, 46], [222, 108])
            context.oceania(
                ink.slope, [112, 60], [126, 68], [142, 54], [150, 66], [164, 40], [172, 60], [182, 48], [200, 38],
                [208, 56],
                [222, 60], [222, 108], [118, 108])
            context.oceania(
                ink.leaf, [50, 112], [74, 90], [92, 82], [112, 88], [134, 78], [160, 72], [188, 76], [222, 66],
                [222, 112])
            for (left, top) in [(92.0, 82.0), (134.0, 78.0), (188.0, 75.0), (208.0, 70.0)] {
                context.oceania(
                    ink.oceaniaForest, [left, top], [left + 7, top + 9], [left + 18, 108], [left + 3, 108],
                    [left + 4, top + 12])
            }
            context.oceaniaPalm(CGPoint(x: 118, y: 100), height: 34, lean: -4, ink)
            context.oceaniaPalm(CGPoint(x: 212, y: 100), height: 70, lean: -5, ink)
            context.oceaniaThicket(104...224, base: 100, height: 10, ink)
            context.oceania(ink.mid, [8, 132], [36, 103, 78, 101], [112, 99, 134, 108], [134, 132])
            context.oceaniaWaves(ink.pale, [52, 107, 13], [78, 104.6, 14], [70, 112, 14])
        }

        static let fort: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [28, 132], [60, 116, 90, 112], [130, 106, 222, 106], [222, 132])
            let wall = Path.oceania([[98, 114], [101, 93], [222, 90], [222, 114]])
            context.fill(wall, with: .color(ink.slope))
            var course = context
            course.clip(to: wall)
            course.oceaniaStones(
                CGRect(x: 96, y: 92, width: 130, height: 24), course: 5.4, [ink.stone, ink.haze, ink.slope, ink.stone])
            context.oceania(ink.haze, [99, 94], [100, 90.4], [222, 87.4], [222, 91])
            context.oceania(ink.slope, [99, 94], [222, 91], [222, 92.2], [99, 95.2])
            sentry(context, ink)
            for (left, wide) in [(104.0, 14.0), (184.0, 17.0), (207.0, 15.0)] {
                context.oceaniaBlades(
                    CGPoint(x: left, y: 115), height: 8, spread: wide * 0.4, count: 6, ink.oceaniaForest)
            }
            context.oceaniaCanopy([[200, 90, 7], [206, 91, 5], [112, 93, 5]], ink)
        }

        private static func sentry(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let drum = Path.oceania([[132, 112], [134, 60], [176, 60], [179, 112]])
            context.fill(drum, with: .color(ink.stone))
            var face = context
            face.clip(to: drum)
            face.oceaniaStones(
                CGRect(x: 131, y: 62, width: 50, height: 50), course: 6.2, [ink.pale, ink.haze, ink.stone, ink.pale])
            face.oceania(ink.slope, [164, 58], [180, 58], [180, 114], [165, 114])
            face.oceaniaStones(
                CGRect(x: 165, y: 62, width: 16, height: 50), course: 6.2, [ink.slope, ink.mid, ink.slope])
            context.oceania(
                ink.slope, [142, 112], [142, 84], [142.6, 74, 150, 73], [157.4, 74, 158, 84], [158, 112])
            context.oceania(
                ink.deep, [144.6, 112], [144.6, 85], [145, 76.6, 151, 76], [157.6, 76.6, 158, 85], [158, 112])
            context.oceania(ink.ridge, [153, 112], [153, 86], [155, 78], [158, 85], [158, 112])
            context.oceania(ink.haze, [129, 62], [130.6, 56.6], [179.4, 56.6], [181, 62])
            context.oceania(ink.slope, [166, 62], [166, 56.6], [179.4, 56.6], [181, 62])
            context.fill(.box(131, 62, 48, 1.4), with: .color(ink.mid))
            let dome = Path.oceania([
                [133, 57], [134, 42, 146, 38], [151, 35.6, 155, 28], [159, 35.6, 164, 38], [176, 42, 177, 57],
            ])
            context.fill(dome, with: .color(ink.stone))
            var cap = context
            cap.clip(to: dome)
            cap.oceania(ink.slope, [155, 26], [180, 40], [180, 58], [163, 58], [164, 44])
            for (left, top, wide) in [(137.0, 50.0, 9.0), (145.0, 43.0, 8.0), (150.0, 51.0, 10.0), (141.0, 55.0, 7.0)] {
                cap.oceania(
                    ink.pale, [left, top], [left + wide, top - 1], [left + wide - 1, top + 1.4], [left + 1, top + 2])
            }
            for (left, top, wide) in [(166.0, 47.0, 7.0), (169.0, 53.0, 6.0)] {
                cap.oceania(
                    ink.mid, [left, top], [left + wide, top + 0.6], [left + wide - 1, top + 2.2], [left + 1, top + 1.6])
            }
            context.disc(CGPoint(x: 155, y: 26.6), 3, ink.stone)
            context.fill(.box(153.4, 28.6, 3.2, 1.6), with: .color(ink.slope))
            context.oceaniaLine(ink.leaf, 1.1, [135, 61], [133, 70, 137, 78])
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.oceaniaTree(CGPoint(x: 206, y: 121), CGSize(width: 23, height: 27), ink)
            for (left, top) in [(200.0, 101.0), (206.0, 98.0), (211.0, 103.0), (203.0, 106.0), (208.0, 107.0)] {
                context.fill(
                    .oceaniaCrown(CGPoint(x: left, y: top), CGSize(width: 5.4, height: 3.8), lobes: 5),
                    with: .color(ink.roof))
            }
            context.oceaniaThicket(150...224, base: 123, height: 6, ink)
            context.oceania(ink.oceaniaSand, [6, 132], [30, 122.6, 70, 122], [222, 122], [222, 132])
            context.oceania(ink.oceaniaPandan, [30, 132], [60, 126.4, 100, 126.4], [222, 125.6], [222, 132])
            for left in [128.0, 150.0, 176.0, 198.0] {
                context.oceaniaRock(CGPoint(x: left, y: 124), CGSize(width: 5, height: 2.8), ink)
            }
            context.ground(ink)
        }

        static func carabao(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 45 + 31 * travel, pace = travel * 4 * 2 * .pi + 0.7
            let team = context.oceaniaPlaced(CGPoint(x: left, y: 128 - 0.4 * abs(sin(pace))), scale: 1.16)
            let wheel = team.oceaniaPlaced(CGPoint(x: -22, y: -8), turn: travel * 5)
            team.oceania(ink.oceaniaHusk, [-34, -14], [-8, -15], [6, -20], [6, -18.4], [-8, -12.6], [-34, -11.6])
            for (spot, top) in [
                (-30.0, -19.6), (-24.6, -20.6), (-19.0, -20.8), (-13.8, -19.8), (-27.4, -23.6), (-21.8, -24.4),
            ] {
                team.disc(CGPoint(x: spot, y: top), 3.4, ink.leaf)
                team.disc(CGPoint(x: spot - 0.8, y: top - 1), 1.3, ink.oceaniaMeadow)
            }
            team.oceania(ink.oceaniaThatch, [-36, -20], [-9, -20], [-10, -13.6], [-35, -13.6])
            for stake in [-34.0, -27.0, -20.0, -13.0] {
                team.fill(.box(stake, -21.6, 1.3, 8.6), with: .color(ink.oceaniaHusk))
            }
            wheel.disc(.zero, 8, ink.oceaniaHusk)
            wheel.disc(.zero, 6.3, ink.oceaniaSand)
            for spoke in 0..<4 {
                let angle = Double(spoke) * .pi / 4
                wheel.oceaniaLine(
                    ink.oceaniaHusk, 1.1, [-7 * cos(angle), -7 * sin(angle)], [7 * cos(angle), 7 * sin(angle)])
            }
            wheel.disc(.zero, 1.9, ink.oceaniaThatch)
            beast(team.oceaniaPlaced(CGPoint(x: 13, y: 0)), ink, pace)
        }

        private static func beast(_ beast: GraphicsContext, _ ink: NativeCountryInk, _ pace: Double) {
            let nod = 0.06 * sin(pace)
            beast.oceaniaStride(
                ink.mid, [-8.4, -11], (11, 4), [pace + .pi, 3.1, -1], foot: ink.deep)
            beast.oceaniaStride(ink.mid, [10, -11], (11, 3.8), [pace - .pi / 2, 3], foot: ink.deep)
            beast.oceaniaLine(ink.ridge, 0.9, [-13.6, -20], [-17.4, -15, -16 + 1.6 * sin(pace), -9])
            beast.oceania(
                ink.ridge, [-14, -19], [-13, -24, -7, -23.4], [2, -22, 7, -24.8], [14, -25.4, 17, -20],
                [17, -12, 11.6, -7.6],
                [2, -3.6, -8, -7.4], [-13.6, -10, -14, -19])
            beast.oceania(
                ink.mid, [-12, -20.6], [-4, -22, 4, -20.6], [10, -22, 13, -21.6], [6, -17, -4, -18.6],
                [-10, -18, -12, -20.6])
            beast.oceaniaStride(
                ink.ridge, [-10, -11.4], (11.4, 4), [pace, 3.5, -1], foot: ink.deep)
            beast.oceaniaStride(ink.ridge, [12, -11.2], (11.2, 3.8), [pace + .pi / 2, 3.3], foot: ink.deep)
            beast.oceania(ink.oceaniaThatch, [5.6, -25.6], [8.4, -26], [9.6, -9], [7, -9])
            beast.oceania(
                ink.haze, [13.8, -13.4], [17, -11.6, 19.6, -13.6], [18.6, -11.4], [15.6, -10.4, 13.4, -11.6])
            let head = beast.oceaniaPlaced(CGPoint(x: 17, y: -18.6), turn: 0.02 + nod, scale: 1.1)
            head.oceania(
                ink.slope, [6.4, -4.2], [5, -9.6, -1, -10.8], [-9, -11.8, -11.6, -18], [-6.6, -14.8, -0.4, -13.4],
                [7, -12, 8.4, -4.6])
            head.oceania(
                ink.ridge, [-4, -4.4], [0, -6.4, 5, -5], [11, -2, 13.6, 2.6], [14.4, 6.6, 10.6, 7], [4, 6.6, -1, 5.4],
                [-5, 1, -4, -4.4])
            head.oceania(ink.slope, [10.8, 0.4], [14.2, 2.6, 13.6, 5.6], [12, 7.4, 9.6, 6.6], [9, 3, 10.8, 0.4])
            head.disc(CGPoint(x: 12.7, y: 3.4), 0.7, ink.deep)
            head.oceania(ink.mid, [1.4, -3], [-5, -3, -8, 1], [-3, 3.4, 2.4, -0.4])
            head.oceania(
                ink.pale, [5.2, -4.4], [3.6, -8.2, -3, -8.6], [-11, -9.2, -14.4, -15.8], [-9, -12.4, -2.8, -11.4],
                [1.4, -10.8, 1.8, -3.8])
            head.disc(CGPoint(x: 6, y: -1.6), 0.8, ink.pale)
        }
    }

    enum NativeNorthernMarianasScene {
        static let shore: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [56, 118], [80, 98, 124, 97], [222, 96], [222, 118])
            context.oceaniaPalm(CGPoint(x: 116, y: 112), height: 60, lean: -7, ink)
            context.oceaniaPalm(CGPoint(x: 130, y: 112), height: 47, lean: 3, ink)
            flame(context, ink)
            context.oceaniaThicket(70...224, base: 112, height: 14, ink)
        }

        private static func flame(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceaniaTree(CGPoint(x: 206, y: 112), CGSize(width: 50, height: 62), ink)
            for (left, top, wide) in [
                (188.0, 66.0, 13.0), (199.0, 59.0, 15.0), (212.0, 61.0, 14.0), (220.0, 70.0, 12.0), (192.0, 77.0, 12.0),
                (206.0, 72.0, 13.0), (216.0, 82.0, 11.0), (201.0, 84.0, 9.0),
            ] {
                context.fill(
                    .oceaniaCrown(CGPoint(x: left, y: top), CGSize(width: wide, height: wide * 0.56), lobes: 7),
                    with: .color(ink.roof))
                context.fill(
                    .oceaniaCrown(
                        CGPoint(x: left - 1, y: top - 1.4), CGSize(width: wide * 0.5, height: wide * 0.24), lobes: 5),
                    with: .color(ink.accent))
            }
        }

        static let stones: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [26, 132], [66, 113, 110, 111], [222, 110], [222, 132])
            context.oceania(ink.oceaniaForest, [96, 119], [140, 111, 222, 113], [222, 119])
            fallen(context.oceaniaPlaced(CGPoint(x: 118, y: 110), turn: 0.08), ink)
            context.oceania(
                ink.pale, [145, 118], [147, 96], [146, 80], [150, 58], [176, 58], [179, 80], [180, 98], [184, 118])
            context.oceania(
                ink.stone, [168, 118], [169, 96], [166, 80], [167, 58], [176, 58], [179, 80], [180, 98], [184, 118])
            context.oceania(
                ink.slope, [176, 118], [176, 98], [173, 78], [173, 58], [176, 58], [179, 80], [180, 98], [184, 118])
            let bowl = Path.oceania([
                [134, 27], [146, 24.6], [164, 24], [182, 24.6], [193, 27], [192, 46, 179, 58], [164, 63, 148, 58],
                [135, 46, 134, 27],
            ])
            context.fill(bowl, with: .color(ink.pale))
            var cap = context
            cap.clip(to: bowl)
            cap.oceania(ink.stone, [170, 22], [176, 40], [166, 64], [200, 64], [200, 22])
            cap.oceania(ink.slope, [184, 22], [184, 42], [174, 64], [200, 64], [200, 22])
            cap.oceania(ink.haze, [132, 30], [194, 30], [194, 22], [132, 22])
            for (left, top, wide) in [
                (142.0, 36.0, 4.4), (152.0, 42.0, 5.0), (161.0, 34.0, 4.0), (147.0, 50.0, 4.4), (163.0, 52.0, 4.0),
                (151.0, 66.0, 4.0), (158.0, 76.0, 5.0), (151.0, 88.0, 4.4), (161.0, 95.0, 4.0), (152.0, 106.0, 5.0),
            ] {
                pit(context, ink.stone, left, top, wide)
            }
            for (left, top, wide) in [
                (178.0, 36.0, 4.0), (172.0, 48.0, 4.4), (170.0, 70.0, 3.6), (172.0, 90.0, 4.0), (173.0, 106.0, 4.4),
            ] {
                pit(context, ink.mid, left, top, wide)
            }
            context.oceania(ink.leaf, [153, 25], [156, 20, 160, 24], [163, 19, 166, 24], [170, 20, 173, 25])
            base(context, ink)
        }

        private static func pit(
            _ context: GraphicsContext, _ color: Color, _ left: Double, _ top: Double, _ wide: Double
        ) {
            context.oceania(
                color, [left, top + wide * 0.4], [left + wide * 0.4, top], [left + wide, top + wide * 0.3],
                [left + wide * 0.8, top + wide * 0.6], [left + wide * 0.2, top + wide * 0.7])
        }

        private static func fallen(_ stone: GraphicsContext, _ ink: NativeCountryInk) {
            stone.oceania(ink.haze, [-26, 6], [-25, -6], [14, -11], [17, -8], [17, 8], [-24, 9])
            stone.oceania(ink.slope, [-26, 6], [-6, 1], [17, -1], [17, 8], [-24, 9])
            stone.oceania(ink.stone, [14, -11], [17, -8], [17, 8], [13, 8])
            for (left, top) in [(-18.0, -4.0), (-8.0, -5.6), (2.0, -7.0)] { pit(stone, ink.slope, left, top, 4) }
        }

        private static func base(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let bowl = context.oceaniaPlaced(CGPoint(x: 201, y: 113), turn: -0.5)
            bowl.oceania(ink.stone, [-13, -8], [13, -8], [12, 3, 4, 8], [-4, 8], [-12, 3, -13, -8])
            bowl.oceania(ink.mid, [3, -8], [13, -8], [12, 3, 4, 8], [0, 8])
            bowl.oceania(ink.pale, [-13, -8], [-11, -11], [11, -11], [13, -8])
            for (left, wide, tall) in [(136.0, 13.0, 8.0), (190.0, 12.0, 7.0), (152.0, 9.0, 5.0), (176.0, 10.0, 6.0)] {
                context.oceaniaRock(CGPoint(x: left, y: 121), CGSize(width: wide, height: tall), ink)
            }
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [14, 132], [50, 121, 100, 120], [222, 119], [222, 132])
            context.oceania(ink.oceaniaSand, [20, 132], [44, 124.6, 90, 124.4], [130, 124.6, 146, 132])
            for (left, tall) in [(150.0, 9.0), (170.0, 7.0), (188.0, 10.0), (210.0, 12.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 129), height: tall, spread: 6, count: 6, ink.oceaniaForest)
            }
            context.oceaniaThicket(160...224, base: 131, height: 5, ink)
            for (left, wide) in [(120.0, 5.0), (136.0, 4.0)] {
                context.oceaniaRock(CGPoint(x: left, y: 129), CGSize(width: wide, height: 3), ink)
            }
            context.ground(ink)
        }

        static func crab(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pace = travel * 26, dusk = ink.roof.mix(with: ink.deep, by: 0.36)
            let crab = context.oceaniaPlaced(CGPoint(x: 44 + 29 * travel, y: 113.6 + 0.4 * sin(pace)), scale: 1.16)
            for (index, root) in [-6.0, 0.0, 6.0].enumerated() {
                limb(crab, dusk, [root + 2, -3], Double(index) * 12 - 13, pace + Double(index) * 2.1 + 3)
            }
            claw(crab.oceaniaPlaced(CGPoint(x: 14.6, y: -1), turn: -0.5 + 0.12 * sin(pace * 0.5)), ink, dusk, 0.86)
            crab.oceania(dusk, [-2, -7.6], [-12, -13, -19, -5], [-22, 4, -13, 6], [-6, 6, -2, 4])
            for (left, top, tall) in [(-5.4, -9.6, 13.0), (-10.8, -10.2, 14.0), (-15.6, -7.4, 11.0)] {
                crab.oceania(
                    ink.oceaniaHusk, [left - 3.6, top + 1.4], [left - 0.6, top - 1.2, left + 2.4, top + 0.6],
                    [left + 0.6, top + tall * 0.5, left + 2, top + tall],
                    [left - 1.4, top + tall + 0.8, left - 4, top + tall * 0.9],
                    [left - 5.6, top + tall * 0.5, left - 3.6, top + 1.4])
            }
            crab.oceania(
                ink.roof, [-5, -7], [0, -14.6, 9, -11.4], [15.4, -8.8, 16.4, -3.4], [14, 3.6, 4, 4.4],
                [-4, 4.4, -5, -7])
            crab.oceania(
                ink.accent, [-2.4, -7.4], [1.6, -12.6, 8, -10.4], [11.4, -8.8, 12.6, -6.4], [5, -9, -2.4, -7.4])
            crab.oceaniaLine(dusk, 1, [-3.4, -2.4], [4.6, -5, 8, 3.4])
            for (index, root) in [-7.0, -1.0, 5.0].enumerated() {
                limb(crab, ink.roof, [root, 1], Double(index) * 12.4 - 17, pace + Double(index) * 2.1)
            }
            for (across, climb) in [(24.0, -24.0), (28.4, -19.6)] {
                crab.oceaniaLine(dusk, 0.9, [13.6, -8.4], [15.4, climb + 1 + sin(pace * 0.4), across, climb])
            }
            for spot in [[9.6, -15.6], [13.6, -14.4]] {
                crab.oceaniaLine(dusk, 1.3, [11, -9.6], spot)
                crab.disc(CGPoint(x: spot[0], y: spot[1]), 1.4, ink.deep)
            }
            claw(crab.oceaniaPlaced(CGPoint(x: 9.6, y: 2.4), turn: 0.06 - 0.12 * sin(pace * 0.5)), ink, ink.roof, 1.06)
        }

        private static func limb(
            _ crab: GraphicsContext, _ color: Color, _ root: [Double], _ spread: Double, _ phase: Double
        ) {
            let step = 2.6 * sin(phase), lift = 2.2 * max(cos(phase), 0)
            let knee = [root[0] + spread * 0.68 + step * 0.4, root[1] - 9 - lift]
            let foot = [root[0] + spread * 1.16 + step, 12.4 - lift]
            crab.oceaniaLine(color, 2.8, root, knee)
            crab.oceania(
                color, [knee[0] - 1.4, knee[1] - 0.8], [knee[0] + 1.4, knee[1]], foot, [foot[0] - 0.8, foot[1]])
        }

        private static func claw(_ arm: GraphicsContext, _ ink: NativeCountryInk, _ color: Color, _ size: Double) {
            var arm = arm
            arm.scaleBy(x: size, y: size)
            arm.oceaniaLine(color, 4, [-1, 0], [5, 1])
            arm.oceania(
                color, [4, -1], [7, -6, 13, -4.6], [15, -3.6, 14.6, -1], [19, 0.4, 23, -1.2], [20, 5.6, 13, 5.8],
                [6, 6, 4, -1])
            arm.oceania(color, [12.4, -4.6], [19, -9, 23.4, -2.6], [18, -3.6, 14.4, -2])
            arm.oceania(ink.accent, [7, -1.4], [9, -4, 12.4, -3.2], [9.6, -1.6, 8, 1])
            for tooth in [16.4, 19.0] { arm.disc(CGPoint(x: tooth, y: -0.8), 0.8, ink.pale) }
        }
    }
#endif
