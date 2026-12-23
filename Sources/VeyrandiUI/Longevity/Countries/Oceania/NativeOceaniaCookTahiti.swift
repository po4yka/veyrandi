#if os(iOS)
    import SwiftUI

    enum NativeCookIslandsScene {
        static let needle: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [86, 108], [104, 84], [118, 74], [128, 66], [140, 62], [152, 50], [176, 46], [190, 58],
                [204, 52], [222, 62], [222, 108])
            context.oceania(
                ink.stone, [158, 52], [160, 42], [157, 34], [161, 26], [160, 18], [165, 12], [170, 9], [176, 12],
                [178, 20], [182, 27], [180, 36], [184, 44], [184, 54])
            context.oceania(
                ink.mid, [172, 54], [174, 42], [171, 32], [174, 22], [172, 10], [176, 12], [178, 20], [182, 27],
                [180, 36],
                [184, 44], [184, 54])
            context.oceania(ink.slope, [163, 46], [165, 34], [163, 26], [166, 26], [168, 36], [166, 48])
            context.oceania(ink.pale, [161, 26], [166, 24], [165, 27], [160.6, 29])
            context.oceania(ink.pale, [159, 41], [165, 39], [164, 42], [159.4, 44])
            context.oceaniaCanopy([[168, 11, 7], [161, 33, 5], [180, 27, 5], [170, 40, 6]], ink)
            context.oceania(
                ink.leaf, [70, 110], [92, 96], [108, 88], [122, 76], [136, 70], [148, 58], [160, 50], [172, 47],
                [184, 51],
                [194, 64], [206, 60], [222, 72], [222, 110])
            for ridge in [
                [148.0, 58.0, 140.0, 78.0, 146.0, 96.0], [172.0, 47.0, 168.0, 70.0, 176.0, 92.0],
                [194.0, 64.0, 190.0, 80.0, 196.0, 96.0], [122.0, 76.0, 118.0, 88.0, 122.0, 98.0],
            ] {
                context.oceania(
                    ink.oceaniaForest, [ridge[0], ridge[1]], [ridge[2] + 8, ridge[3] - 6], [ridge[4] + 14, ridge[5]],
                    [ridge[4], ridge[5]], [ridge[2] + 3, ridge[3]])
            }
            context.oceaniaCanopy([[156, 52, 8], [164, 48, 9], [174, 47, 9], [183, 52, 8]], ink)
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.oceaniaPalm(CGPoint(x: 212, y: 106), height: 60, lean: 3, ink)
            context.oceaniaThicket(74...224, base: 106, height: 15, ink)
            context.oceania(ink.leaf, [50, 124], [70, 107, 100, 105.6], [222, 104.6], [222, 124])
            nave(context, ink)
            context.fill(.box(104, 52, 22, 54), with: .color(ink.pale))
            context.fill(.box(120, 52, 6, 54), with: .color(ink.stone))
            for top in [68.0, 86.0] {
                context.fill(.box(103, top, 24, 1.8), with: .color(ink.haze))
                context.fill(.box(103, top + 1.8, 24, 0.9), with: .color(ink.slope))
            }
            context.oceania(ink.leaf, [101, 53], [115, 37], [129, 53])
            context.oceania(ink.oceaniaForest, [115, 37], [129, 53], [120, 53])
            context.fill(.box(114.4, 32, 1.2, 6), with: .color(ink.ridge))
            lancet(context, ink, CGRect(x: 108, y: 56, width: 7, height: 11))
            context.oceania(ink.oceaniaForest, [121.4, 67], [121.4, 60], [123, 57], [124.6, 60], [124.6, 67])
            lancet(context, ink, CGRect(x: 109, y: 73, width: 5, height: 10))
            context.oceania(ink.leaf, [107, 106], [107, 96], [111.6, 90], [116, 96], [116, 106])
            context.oceania(ink.ridge, [108.4, 106], [108.4, 97], [111.6, 92.6], [114.6, 97], [114.6, 106])
            context.fill(.box(102, 103.6, 26, 2.8), with: .color(ink.stone))
        }

        private static func lancet(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            for (inset, color) in [(0.0, ink.leaf), (1.1, ink.deep)] {
                let left = frame.minX + inset, right = frame.maxX - inset, base = frame.maxY - inset
                let spring = frame.minY + frame.width * 0.7
                context.oceania(
                    color, [left, base], [left, spring],
                    [left + 0.2, spring - frame.width * 0.4, frame.midX, frame.minY + inset],
                    [right - 0.2, spring - frame.width * 0.4, right, spring], [right, base])
            }
            context.fill(.box(frame.midX - 0.4, frame.minY + 2, 0.8, frame.height - 3), with: .color(ink.leaf))
        }

        private static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.box(126, 80, 84, 26), with: .color(ink.pale))
            context.oceania(ink.stone, [210, 106], [210, 80], [216, 66], [222, 78], [222, 106])
            for index in 0..<5 {
                let left = 131 + Double(index) * 16.4
                lancet(context, ink, CGRect(x: left, y: 85, width: 7.4, height: 15))
                context.oceania(
                    ink.stone, [left + 9.6, 106], [left + 9.6, 86], [left + 11.4, 83.4], [left + 13.8, 86],
                    [left + 14.6, 106])
                context.fill(.box(left + 12.8, 88, 1.8, 18), with: .color(ink.slope))
            }
            context.fill(.box(126, 103.6, 84, 2.6), with: .color(ink.stone))
            context.fill(.box(126, 80, 84, 1.6), with: .color(ink.slope))
            context.oceania(ink.leaf, [124, 81], [126, 61], [214, 61], [212, 81])
            for index in 0..<13 {
                context.oceaniaLine(
                    ink.oceaniaForest, 0.8, [131 + Double(index) * 6.6, 62], [130 + Double(index) * 6.5, 80.4])
            }
            context.oceania(ink.oceaniaForest, [214, 61], [212, 81], [224, 81], [224, 70])
            context.fill(.box(126, 59.8, 88.6, 1.8), with: .color(ink.pale))
        }

        static let shore: NativeCountryDrawing = { context, ink in
            for (left, wide) in [(136.0, 9.0), (150.0, 7.0), (163.0, 10.0), (179.0, 8.0), (193.0, 10.0)] {
                context.fill(.box(left, 109, wide, 4.6), with: .color(ink.pale))
                context.fill(.box(left + wide - 2.4, 109, 2.4, 4.6), with: .color(ink.slope))
                context.fill(.box(left - 0.8, 108, wide + 1.6, 1.6), with: .color(ink.haze))
            }
            context.oceaniaTree(CGPoint(x: 216, y: 114), CGSize(width: 20, height: 25), ink)
            context.oceaniaStones(
                CGRect(x: 96, y: 114, width: 128, height: 7), course: 3.6, [ink.stone, ink.slope, ink.pale, ink.slope])
            context.fill(.box(95, 113, 129, 1.6), with: .color(ink.haze))
            context.oceania(ink.oceaniaSand, [52, 126], [72, 118.6, 98, 118], [222, 119.6], [222, 126])
            context.oceania(ink.mid, [0, 132], [22, 119.6, 64, 119.4], [130, 120.4, 222, 122], [222, 132])
            context.oceaniaWaves(ink.pale, [18, 125, 14], [116, 124, 17], [150, 126.6, 18], [188, 125, 18])
            context.ground(ink)
        }

        static func vaka(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 47 + 28 * travel.oceaniaRise
            context.oceaniaWake(ink.pale, (left - 42)...(left - 16), 124.6, travel)
            let boat = context.oceaniaPlaced(
                CGPoint(x: left, y: 121 + 0.7 * sin(travel * 12)), turn: 0.03 * sin(travel * 10), scale: 1.02)
            let fill = 1.8 * sin(travel * 8)
            for (mast, tall) in [(-12.0, 0.84), (10.0, 1.0)] {
                boat.oceaniaLine(ink.oceaniaHusk, 1.4, [mast, -5], [mast + 1, -43 * tall])
                boat.oceaniaSail(
                    [ink.roof, ink.accent, ink.oceaniaHusk], [mast + 1.6, -8], [mast + 7, -54 * tall],
                    [mast - 2 + fill, -34 * tall], [mast - 14, -43 * tall])
            }
            boat.oceaniaLine(ink.ridge, 0.7, [11, -43], [29, -8])
            boat.oceaniaLine(ink.ridge, 0.7, [-11, -36], [-27, -8])
            boat.oceania(
                ink.mid, [-29, -9], [-23, -5], [24, -5], [31, -10.4], [28, -1, 23, 1], [-22, 1], [-28, -2, -29, -9])
            boat.oceania(ink.oceaniaThatch, [-23, -7], [25, -7], [25, -4.2], [-23, -4.2])
            boat.oceania(ink.oceaniaStraw, [-7, -7], [-5.4, -12.6], [4.4, -12.6], [6, -7])
            boat.oceania(ink.oceaniaReed, [-8.4, -11.4], [-5.6, -14.6], [4.6, -14.6], [7.4, -11.4])
            for post in stride(from: -21.0, through: 23, by: 5.5) {
                boat.fill(.box(post, -9.6, 0.9, 3), with: .color(ink.oceaniaHusk))
            }
            boat.oceaniaLine(ink.oceaniaHusk, 0.8, [-21, -9.6], [23, -9.6])
            boat.oceania(
                ink.ridge, [-32, -8.6], [-26, -3.4], [24, -3.4], [34, -10.6], [32, 0.6, 25, 4], [-24, 4],
                [-31, 0, -32, -8.6])
            boat.oceania(
                ink.pale, [-31.6, -6.6], [-26, -2], [24.6, -2], [33.4, -8.4], [32.6, -5.8], [25, -0.4], [-26.4, -0.4],
                [-31, -4])
            boat.oceaniaLine(ink.oceaniaHusk, 1.3, [-24, -6], [-35, 4.6])
            context.oceaniaWaves(ink.pale, [left - 18, 126, 17], [left + 10, 126.4, 22])
        }
    }

    enum NativeFrenchPolynesiaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [166, 100], [180, 72], [188, 56], [195, 46], [201, 50], [206, 45], [213, 54], [222, 60],
                [222, 100])
            context.oceania(
                ink.slope, [195, 46], [201, 50], [206, 45], [213, 54], [222, 60], [222, 100], [204, 100], [200, 70])
            context.oceania(
                ink.slope, [98, 92], [108, 70], [115, 52], [117, 38], [121, 27], [124, 18], [131, 14], [139, 15],
                [145, 11], [156, 12], [163, 16], [166, 24], [170, 28], [172, 40], [178, 48], [181, 58], [194, 92])
            context.oceania(
                ink.mid, [150, 92], [153, 62], [149, 44], [154, 30], [151, 11.6], [156, 12], [163, 16], [166, 24],
                [170, 28], [172, 40], [178, 48], [181, 58], [194, 92])
            context.oceania(
                ink.stone, [115, 52], [117, 38], [121, 27], [124, 18], [131, 14], [130, 28], [126, 40], [127, 54],
                [118, 58], [113, 57])
            context.oceania(
                ink.stone, [139, 15], [145, 11], [146, 24], [141, 38], [143, 52], [137, 44], [139, 30])
            for (left, top, tall) in [
                (133.0, 24.0, 24.0), (124.0, 22.0, 16.0), (145.0, 34.0, 24.0), (120.0, 44.0, 16.0),
            ] {
                context.oceania(
                    ink.mid, [left, top], [left + 2, top + tall * 0.4], [left + 1, top + tall],
                    [left - 1, top + tall * 0.5])
            }
            for (left, top, tall) in [
                (158.0, 18.0, 22.0), (163.0, 34.0, 22.0), (155.0, 42.0, 20.0), (172.0, 48.0, 16.0),
            ] {
                context.oceania(
                    ink.ridge, [left, top], [left + 2, top + tall * 0.4], [left + 1, top + tall],
                    [left - 1, top + tall * 0.5])
            }
            foothills(context, ink)
        }

        private static func foothills(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceaniaCanopy([[126, 17, 6], [148, 11, 7], [156, 12, 8], [168, 27, 6]], ink)
            context.oceania(
                ink.leaf, [48, 106], [70, 94], [88, 86], [102, 74], [113, 66], [121, 54], [127, 62], [134, 56],
                [141, 68],
                [149, 60], [156, 70], [164, 60], [172, 66], [180, 74], [190, 64], [200, 72], [210, 64], [222, 72],
                [222, 106])
            for (left, top, low) in [
                (121.0, 54.0, 92.0), (134.0, 56.0, 96.0), (149.0, 60.0, 94.0), (164.0, 60.0, 97.0), (190.0, 64.0, 96.0),
                (210.0, 64.0, 94.0), (102.0, 74.0, 98.0), (86.0, 87.0, 101.0),
            ] {
                context.oceania(
                    ink.oceaniaForest, [left, top], [left + 6, top + (low - top) * 0.36], [left + 15, low],
                    [left + 2, low],
                    [left + 3, top + (low - top) * 0.5])
            }
            context.oceaniaThicket(56...224, base: 104, height: 10, ink)
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [26, 104, 72, 102], [222, 101], [222, 132])
            context.oceania(
                ink.ridge, [104, 102], [178, 102], [170, 105.4], [174, 107], [158, 110], [162, 112], [146, 118],
                [138, 112], [126, 110], [130, 107], [112, 105.4])
            context.oceania(
                ink.slope, [24, 118], [60, 108, 104, 113], [150, 119, 222, 112], [222, 120], [150, 126, 100, 119],
                [60, 115, 24, 118])
            context.oceaniaOval(ink.oceaniaSand, 98, 101, (38, 6))
            for (left, tall) in [(108.0, 11.0), (118.0, 14.0), (127.0, 10.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 103), height: tall, spread: 6, count: 7, ink.oceaniaMeadow)
            }
            context.oceaniaThicket(101...133, base: 104, height: 7, ink)
            context.oceaniaWaves(
                ink.pale, [38, 111, 14], [120, 114, 16], [146, 108, 13], [108, 121, 18], [20, 122, 13])
        }

        static let motu: NativeCountryDrawing = { context, ink in
            for (left, base, scale) in [(140.0, 116.0, 0.74), (165.0, 119.0, 0.9), (194.0, 123.0, 1.1)] {
                bungalow(context.oceaniaPlaced(CGPoint(x: left, y: base), scale: scale), ink)
            }
            context.oceaniaWaves(ink.pale, [132, 126, 17], [160, 128, 18], [84, 127, 15])
            context.ground(ink)
        }

        private static func bungalow(_ hut: GraphicsContext, _ ink: NativeCountryInk) {
            for post in [2.0, 8.0, 14.0, 20.0, 26.0] {
                hut.fill(.box(post, -9, 1.3, 10), with: .color(ink.oceaniaHusk))
                hut.fill(.box(post - 1, 0.6, 3.4, 0.9), with: .color(ink.pale))
            }
            hut.fill(.box(-3, -11, 34, 2.4), with: .color(ink.oceaniaThatch))
            hut.fill(.box(-3, -9.2, 34, 0.9), with: .color(ink.oceaniaHusk))
            hut.fill(.box(3, -20, 23, 9), with: .color(ink.oceaniaStraw))
            hut.fill(.box(19, -20, 7, 9), with: .color(ink.oceaniaReed))
            for left in [5.0, 13.4] { hut.fill(.box(left, -18, 4.6, 7), with: .color(ink.deep)) }
            hut.fill(.box(7, -18, 0.8, 7), with: .color(ink.pale))
            hut.fill(.box(-2, -14.6, 5, 0.9), with: .color(ink.oceaniaHusk))
            hut.fill(.box(-2, -14.6, 0.9, 4), with: .color(ink.oceaniaHusk))
            let roof = Path.oceania([[-3, -18.6], [8, -34], [18, -34], [31, -18.6]])
            hut.fill(roof, with: .color(ink.oceaniaThatch))
            hut.oceania(ink.oceaniaReed, [18, -34], [31, -18.6], [20, -18.6])
            hut.oceaniaThatched(roof, [-30, -25, -20.6], across: -4...20, ink.oceaniaReed)
            hut.oceaniaPill(ink.oceaniaStraw, 6.4, -35.4, (13.2, 2.4))
        }

        static func canoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 36 + 40 * travel
            context.oceaniaWake(ink.pale, (left - 40)...(left - 14), 122.6, travel)
            let boat = context.oceaniaPlaced(
                CGPoint(x: left, y: 119.6 + 0.6 * sin(travel * 12)), turn: 0.04 * sin(travel * 9), scale: 1.02)
            let fill = 2 * sin(travel * 8)
            boat.oceaniaLine(ink.oceaniaHusk, 1.4, [6, -3], [6.6, -47])
            let sail = Path.oceania([
                [6, -7], [13, -30, 3, -55], [-1 + fill, -47, -5, -45], [-15 + fill, -28, -15, -9],
            ])
            boat.fill(sail, with: .color(ink.pale))
            var cloth = boat
            cloth.clip(to: sail)
            for seam in [-17.0, -27.0, -37.0] {
                cloth.oceaniaLine(ink.stone, 0.8, [-18, seam], [-2, seam + 4, 14, seam - 1])
            }
            cloth.oceania(ink.accent, [-20, -12.6], [14, -15], [14, -5], [-20, -5])
            boat.oceaniaLine(ink.oceaniaHusk, 1.3, [6, -7], [13, -30, 3, -55])
            boat.oceaniaLine(ink.oceaniaHusk, 1.1, [6, -8], [-16, -8.6])
            boat.oceaniaLine(ink.ridge, 0.7, [6.6, -47], [26, -5])
            boat.oceania(
                ink.oceaniaMeadow, [-31, -7.6], [-25, -3.4], [24, -3.4], [33, -6.4], [29, 1.4, 22, 2.6], [-23, 2.6],
                [-30, 0, -31, -7.6])
            boat.oceania(
                ink.leaf, [-30.4, -2.8], [-24, 0.4], [24, 0.4], [30, -2], [27, 1.6, 22, 2.6], [-23, 2.6],
                [-29, 1, -30.4, -2.8])
            boat.oceaniaLine(ink.oceaniaHusk, 0.9, [-24, -3.4], [23, -3.4])
            for spar in [-13.0, 14.0] {
                boat.oceaniaLine(ink.oceaniaStraw, 1.3, [spar, -4], [spar - 2, -5.4, spar - 3, 4])
            }
            boat.oceania(ink.oceaniaStraw, [-22, 4.6], [-18, 3], [16, 3], [21, 2.4], [17, 6.2], [-19, 6.2])
            boat.oceaniaLine(ink.oceaniaHusk, 1.2, [-23, -5], [-33, 4])
        }
    }
#endif
