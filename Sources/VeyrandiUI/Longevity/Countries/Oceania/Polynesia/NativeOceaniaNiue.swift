#if os(iOS)
    import SwiftUI

    enum NativeNiueScene {
        static let horizon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [40, 124], [62, 101, 100, 100], [222, 99], [222, 124])
            context.oceania(ink.stone, [118, 102], [124, 92], [142, 90], [156, 93], [170, 102])
            context.oceania(ink.mid, [118, 102], [126, 97], [146, 96], [170, 102])
            context.oceaniaCanopy([[126, 91, 8], [134, 89, 9], [143, 89, 9], [152, 91, 9]], ink)
            context.oceaniaPalm(CGPoint(x: 188, y: 60), height: 47, lean: 6, ink)
            context.oceaniaPalm(CGPoint(x: 170, y: 60), height: 38, lean: -4, ink)
            context.oceaniaPalm(CGPoint(x: 205, y: 58), height: 36, lean: -3, ink)
        }

        static let arch: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [30, 110, 72, 109], [222, 108], [222, 132])
            context.oceania(
                ink.mid, [122, 116], [120, 102], [117, 92], [122, 80], [132, 72], [146, 70], [158, 76], [166, 90],
                [163, 104], [168, 116], [160, 116], [156, 104], [158, 92], [152, 82], [142, 78], [132, 80], [126, 88],
                [125, 98], [128, 116])
            let rock = Path.oceania([
                [224, 117], [224, 46], [206, 43], [188, 45], [170, 45], [152, 48], [134, 49], [116, 56], [103, 62],
                [94, 72], [92, 79], [98, 84], [96, 90], [102, 96], [100, 104], [96, 116], [122, 116], [120, 102],
                [117, 92], [122, 80], [132, 72], [146, 70], [158, 76], [166, 90], [163, 104], [168, 116],
            ])
            context.fill(rock, with: .color(ink.stone))
            var face = context
            face.clip(to: rock)
            strata(face, ink)
            cave(context, ink)
            for (left, top, drop) in [
                (127.0, 75.0, 6.0), (133.0, 71.0, 9.0), (139.0, 70.0, 6.0), (145.0, 69.6, 10.0), (151.0, 72.0, 6.0),
                (157.0, 75.0, 7.0),
            ] {
                context.oceania(ink.slope, [left - 1.8, top], [left + 1.8, top], [left, top + drop])
            }
            context.oceaniaCanopy(
                [
                    [104, 62, 11], [113, 58, 13], [123, 54, 13], [134, 51, 14], [145, 51, 13], [156, 49, 14],
                    [167, 48, 14], [178, 47, 15], [190, 47, 15], [202, 45, 15], [213, 46, 15], [221, 48, 14],
                ], ink)
            context.oceaniaCanopy([[182, 66, 8], [208, 64, 10], [108, 74, 6], [219, 88, 9]], ink)
        }

        private static func strata(_ face: GraphicsContext, _ ink: NativeCountryInk) {
            face.oceania(ink.slope, [90, 80], [106, 78], [112, 88], [108, 102], [114, 118], [90, 118])
            face.oceania(
                ink.slope, [168, 118], [164, 100], [172, 88], [186, 96], [200, 90], [226, 98], [226, 118])
            face.oceania(ink.mid, [90, 104], [124, 107], [124, 118], [90, 118])
            face.oceania(ink.mid, [160, 107], [226, 105], [226, 118], [160, 118])
            for (left, top, width) in [
                (106.0, 67.0, 12.0), (124.0, 60.0, 16.0), (146.0, 62.0, 14.0), (166.0, 60.0, 17.0),
                (190.0, 62.0, 15.0), (172.0, 72.0, 16.0), (196.0, 76.0, 20.0), (170.0, 84.0, 12.0),
                (208.0, 88.0, 14.0), (102.0, 88.0, 10.0),
            ] {
                face.oceania(
                    ink.pale, [left, top], [left + width * 0.6, top - 1.6], [left + width, top],
                    [left + width * 0.7, top + 1.6], [left + width * 0.2, top + 1.8])
            }
            for (left, top, tall) in [
                (112.0, 70.0, 12.0), (128.0, 63.0, 7.0), (160.0, 64.0, 10.0), (168.0, 74.0, 16.0),
                (184.0, 66.0, 13.0), (192.0, 80.0, 15.0), (204.0, 68.0, 12.0), (214.0, 76.0, 14.0),
                (106.0, 94.0, 12.0), (112.0, 98.0, 9.0),
            ] {
                face.oceania(
                    ink.mid, [left, top], [left + 2.2, top + tall * 0.3], [left + 1.2, top + tall],
                    [left - 1, top + tall * 0.5])
            }
        }

        private static func cave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(
                ink.ridge, [178, 116], [180, 102], [186, 94], [195, 92], [203, 97], [207, 106], [208, 116])
            context.oceania(ink.deep, [184, 116], [186, 105], [192, 99], [199, 101], [203, 116])
            for left in [186.0, 192.0, 198.0] {
                context.oceania(ink.slope, [left - 1.6, 95], [left + 1.6, 95], [left, 101])
            }
        }

        static let reef: NativeCountryDrawing = { context, ink in
            for (left, wide) in [(90.0, 36.0), (156.0, 68.0)] {
                context.fill(
                    .oceaniaMound(left...(left + wide), base: 118.6, height: 5, phase: 1), with: .color(ink.pale))
            }
            context.oceania(
                ink.slope, [104, 132], [112, 124], [128, 122.6], [140, 124.4], [156, 121], [178, 122.4], [198, 119],
                [222, 118], [222, 132])
            context.oceania(
                ink.stone, [118, 132], [126, 126.4], [146, 126.6], [164, 123.6], [186, 125], [204, 121.4], [222, 121],
                [222, 132])
            for (left, top, wide) in [(136.0, 127.0, 15.0), (160.0, 125.4, 13.0), (184.0, 126.6, 18.0)] {
                context.oceaniaPill(ink.mid, left, top, (wide, 2.4))
                context.fill(.box(left + 3, top + 0.6, wide * 0.4, 0.8), with: .color(ink.pale))
            }
            for (left, tall) in [(130.0, 5.0), (154.0, 6.0), (180.0, 5.0), (206.0, 8.0), (216.0, 6.0)] {
                context.oceaniaRock(
                    CGPoint(x: left, y: 125 - (left - 130) * 0.03), CGSize(width: tall * 2, height: tall), ink)
            }
            context.oceaniaWaves(
                ink.pale, [24, 124, 15], [92, 123, 14], [80, 127, 16], [38, 128, 13], [128, 112, 14], [146, 110, 9])
            context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = travel * travel * (3 - 2 * travel), level = 118.0
            let center = CGPoint(x: 56 + 6 * rise, y: 121.6 - 27 * rise), turn = -0.17 - 0.95 * rise
            let puff = max(1 - travel * 2.6, 0)
            if puff > 0.04 {
                for (across, climb, size) in [(0.0, 9.0, 5.0), (-4.0, 16.0, 7.0), (3.6, 18.0, 7.6), (-1.0, 24.0, 8.6)] {
                    context.disc(CGPoint(x: 78 + across, y: level - 4 - climb * puff), size * 0.62 * puff, ink.haze)
                }
                context.oceania(
                    ink.haze, [76.8, level - 3], [75, level - 14 * puff], [81, level - 14 * puff], [79.2, level - 3])
            }
            var sea = context
            sea.clip(to: .box(0, 0, 220, level))
            body(sea.oceaniaPlaced(center, turn: turn, scale: 1.24), ink, travel)
            let swell = 0.5 + 0.5 * rise
            context.fill(
                .oceaniaMound((52 - 12 * swell)...(64 + 18 * swell), base: level + 2, height: 3 + 7 * rise, phase: 3),
                with: .color(ink.pale))
            context.oceaniaWaves(ink.slope, [44, level + 2.6, 16], [66, level + 3, 18])
            for (index, drop) in [(-17.0, 11.0), (-22.0, 20.0), (24.0, 13.0), (30.0, 21.0), (20.0, 24.0)].enumerated() {
                let reach = max(rise - 0.2, 0) * 1.25
                context.disc(
                    CGPoint(x: 60 + drop.0 * reach, y: level + 1 - drop.1 * reach), 1 + 0.3 * Double(index % 3),
                    ink.haze)
            }
        }

        private static func body(_ whale: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let flap = -0.36 + 0.26 * sin(travel * 5)
            whale.oceania(ink.ridge, [-26, -1], [-33, -7], [-38, -6], [-34, 0], [-38, 5], [-33, 6], [-26, 2])
            whale.oceania(ink.mid, [6, 5], [2, 13, -8, 20], [-9, 14, 0, 4])
            whale.oceania(
                ink.ridge, [-28, 0], [-18, -6, -8, -7.6], [-6, -9.6], [-3, -8], [6, -8.6, 14, -7.6],
                [22, -6.6, 27.6, -1.6],
                [28.4, 0.6, 26, 2], [10, 9.6, -6, 6], [-18, 4, -28, 0])
            whale.oceania(
                ink.pale, [26.6, 1.4], [28.4, 4, 25, 5.6], [16, 10.6, 5, 9.6], [-6, 8.6, -18, 3], [-4, 5, 6, 3],
                [16, 0.4, 26.6, 1.4])
            for (start, end, drop) in [(24.0, -8.0, 3.0), (23.4, -5.0, 4.8), (21.0, -2.0, 6.6), (16.0, 1.0, 8.3)] {
                whale.oceaniaLine(ink.slope, 0.7, [start, drop], [(start + end) / 2, drop + 1.6, end, drop + 0.6])
            }
            for knob in [[25.0, -2.8], [22.0, -4.4], [18.6, -5.6], [23.4, 0.2], [19.6, -1.4]] {
                whale.disc(CGPoint(x: knob[0], y: knob[1]), 0.8, ink.slope)
            }
            whale.disc(CGPoint(x: 11.6, y: 0.4), 0.9, ink.pale)
            whale.disc(CGPoint(x: 11.8, y: 0.4), 0.5, ink.deep)
            let fin = whale.oceaniaPlaced(CGPoint(x: 7, y: 3), turn: flap)
            fin.oceania(
                ink.stone, [-2.6, 0], [-8, 6, -13, 17], [-13.4, 20, -11.6, 19.6], [-9.4, 18], [-7.6, 15], [-5.4, 13.4],
                [-3.8, 10], [-1, 7.4], [3, 0.4])
            fin.oceania(ink.slope, [-2.6, 0], [-8, 6, -13, 17], [-13.2, 19.4], [-7, 9, 0, 0.4])
        }
    }
#endif
