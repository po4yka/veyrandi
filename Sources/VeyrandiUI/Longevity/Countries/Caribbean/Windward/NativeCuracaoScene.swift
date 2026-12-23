#if os(iOS)
    import SwiftUI

    struct NativeCuracaoFacade {
        let frame: CGRect
        let color: Color
        let gable: [(Double, Double)]
        let bays: Int
        var rows = 2

        static let scroll = [
            (0.0, 0.0), (0.02, 4.0), (0.12, 5.0), (0.16, 9.0), (0.28, 10.0), (0.32, 14.0), (0.42, 15.0), (0.5, 19.0),
            (0.58, 15.0), (0.68, 14.0), (0.72, 10.0), (0.84, 9.0), (0.88, 5.0), (0.98, 4.0), (1.0, 0.0),
        ]
        static let steps = [
            (0.0, 0.0), (0.0, 3.0), (0.16, 3.0), (0.16, 7.0), (0.32, 7.0), (0.32, 11.0), (0.68, 11.0), (0.68, 7.0),
            (0.84, 7.0),
            (0.84, 3.0), (1.0, 3.0), (1.0, 0.0),
        ]
        static let bell = [
            (0.0, 0.0), (0.06, 4.0), (0.18, 6.0), (0.24, 11.0), (0.34, 14.6), (0.5, 16.0), (0.66, 14.6), (0.76, 11.0),
            (0.82, 6.0), (0.94, 4.0), (1.0, 0.0),
        ]
        static let peak = [(0.0, 0.0), (0.5, 13.0), (1.0, 0.0)]
    }

    enum NativeCuracaoScene {
        static let houses = NativeCaribbeanPen.layer { pen, ink in
            let yellow = ink.accent.mix(with: ink.pale, by: 0.36), warm = ink.accent.mix(with: ink.pale, by: 0.62)
            let row = [
                NativeCuracaoFacade(
                    frame: CGRect(x: 131, y: 58, width: 15, height: 51), color: ink.stone, gable: [], bays: 2, rows: 3),
                NativeCuracaoFacade(
                    frame: CGRect(x: 147, y: 66, width: 20, height: 43), color: ink.caribbeanRose,
                    gable: NativeCuracaoFacade.bell, bays: 3),
                NativeCuracaoFacade(
                    frame: CGRect(x: 168, y: 72, width: 17, height: 37), color: ink.caribbeanMint,
                    gable: NativeCuracaoFacade.steps, bays: 2),
                NativeCuracaoFacade(
                    frame: CGRect(x: 186, y: 60, width: 19, height: 49), color: warm, gable: NativeCuracaoFacade.scroll,
                    bays: 3, rows: 3),
                NativeCuracaoFacade(
                    frame: CGRect(x: 206, y: 70, width: 19, height: 39), color: ink.caribbeanCoral,
                    gable: NativeCuracaoFacade.peak, bays: 3),
            ]
            for house in row { draw(house, pen, ink) }
            draw(
                NativeCuracaoFacade(
                    frame: CGRect(x: 100, y: 56, width: 30, height: 53), color: yellow,
                    gable: NativeCuracaoFacade.scroll,
                    bays: 4, rows: 3), pen, ink)
            for (left, width, stripe) in [
                (101.0, 13.0, ink.leaf), (116.0, 13.0, ink.leaf), (148.0, 18.0, ink.roof), (187.0, 17.0, ink.mid),
            ] { awning(pen, ink, CGRect(x: left, y: 94.6, width: width, height: 4.6), stripe) }
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 113.4, from: 16)
            pen.shape(ink.pale, [(96, 108.6), (220, 108.6), (220, 111), (94, 111)])
            pen.shape(ink.stone, [(94, 111), (220, 111), (220, 116.6), (98, 116.6)])
            for joint in stride(from: 104.0, to: 220, by: 9) { pen.box(ink.slope, joint, 111, 0.8, 5.6) }
            for across in [139.0, 177.0, 212.0] {
                pen.box(ink.deep, across, 92, 1.2, 17)
                pen.box(ink.deep, across - 0.8, 106.4, 2.8, 2.6)
                pen.shape(
                    ink.accent, [(across - 1.4, 87.6), (across + 2.6, 87.6), (across + 1.8, 92), (across - 0.6, 92)])
                pen.shape(ink.deep, [(across - 2, 87.8), (across + 0.6, 85.4), (across + 3.2, 87.8)])
            }
            pen.surf(96, 220, 117.6, height: 1.2)
            pen.swell(ink.slope, [(40, 124, 32), (104, 126, 40), (164, 122, 34)])
            pen.ripples([(36, 120.6, 10), (118, 121, 14), (182, 125.6, 14)])
        }

        static let bridge = NativeCaribbeanPen.layer { pen, ink in
            for left in stride(from: 32.0, to: 92, by: 13.6) {
                pen.shape(ink.ridge, [(left, 113), (left + 10, 113), (left + 8.6, 118.4), (left + 1.4, 118.4)])
                pen.shape(ink.mid, [(left, 113), (left + 4, 113), (left + 4, 118.4), (left + 1.4, 118.4)])
                pen.surf(left - 1, left + 11, 119, height: 1)
            }
            pen.box(ink.ridge, 29, 110.6, 75, 2.8)
            pen.box(ink.pale, 28.4, 109.4, 76, 1.4)
            pen.balusters(ink.mid, 44, 105, 58, 4.8)
            for across in stride(from: 52.0, to: 104, by: 15) {
                pen.context.stroke(
                    Path { path in
                        path.addArc(
                            center: CGPoint(x: across, y: 109.4), radius: 9.4, startAngle: .degrees(180),
                            endAngle: .degrees(0), clockwise: false)
                    }, with: .color(ink.ridge), lineWidth: 1.1)
                for angle in stride(from: 0.15, through: 0.85, by: 0.14) {
                    pen.oval(
                        ink.accent, across - cos(angle * .pi) * 9.4, 109.4 - sin(angle * .pi) * 9.4, 1.8, 1.8)
                }
            }
            pen.box(ink.caribbeanSand, 31, 100.6, 11, 9)
            pen.box(ink.deep, 33, 102.6, 3, 3.6)
            pen.box(ink.deep, 37.6, 102.6, 3, 7)
            pen.shape(ink.roof, [(29.6, 101), (33, 96.6), (40, 96.6), (43.4, 101)])
            pen.context.ground(ink)
        }

        private static func draw(_ house: NativeCuracaoFacade, _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let frame = house.frame, left = frame.minX, top = frame.minY, width = frame.width
            pen.shape(
                ink.roof,
                [(left - 0.6, top), (left + 2.6, top - 8), (left + width - 2.6, top - 8), (left + width + 0.6, top)])
            for rib in stride(from: left + 4, to: left + width - 3, by: 2.6) {
                pen.box(ink.caribbeanCoral, rib, top - 7.6, 0.8, 7)
            }
            if !house.gable.isEmpty {
                pen.shape(ink.pale, house.gable.map { (left - 0.6 + $0.0 * (width + 1.2), top - $0.1 * 0.96) })
                pen.shape(
                    house.color,
                    house.gable.map { (left + 1.6 + $0.0 * (width - 3.2), top + 0.4 - max($0.1 - 1.8, 0) * 0.9) })
                pen.box(ink.pale, left + width / 2 - 1.9, top - 7.6, 3.8, 5.4)
                pen.box(ink.deep, left + width / 2 - 1.1, top - 6.8, 2.2, 3.8)
            }
            pen.box(house.color, left, top, width, frame.height)
            pen.box(ink.pale, left - 0.8, top - 0.4, width + 1.6, 1.7)
            pen.box(ink.pale, left, top, 1, frame.height)
            pen.box(ink.pale, left + width - 1, top, 1, frame.height)
            let floor = (frame.height - 15) / Double(house.rows), step = (width - 3) / Double(house.bays)
            for row in 0..<house.rows {
                let level = top + 3.4 + Double(row) * floor
                for bay in 0..<house.bays {
                    let across = left + 1.5 + (Double(bay) + 0.5) * step
                    pen.box(ink.pale, across - 2.1, level, 4.2, floor - 4.4)
                    pen.box(ink.deep, across - 1.3, level + 0.8, 2.6, floor - 6)
                    pen.box(ink.pale, across - 2.5, level + floor - 4.4, 5, 0.9)
                }
            }
            pen.box(ink.pale, left, frame.maxY - 15, width, 1.1)
            for bay in 0..<house.bays {
                let across = left + 1.5 + (Double(bay) + 0.5) * step
                pen.arch(ink.pale, across - 2.5, frame.maxY - 12.4, 5, 12.4)
                pen.arch(ink.deep, across - 1.6, frame.maxY - 11.4, 3.2, 11.4)
            }
        }

        private static func awning(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ frame: CGRect, _ stripe: Color
        ) {
            let count = Int(frame.width / 2.4), step = frame.width / Double(count)
            for band in 0..<count {
                let left = frame.minX + Double(band) * step
                let color = band.isMultiple(of: 2) ? stripe : ink.pale
                pen.box(color, left, frame.minY, step, frame.height)
                pen.oval(color, left + step / 2, frame.maxY, step, 1.8)
            }
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink)
                .moved(56 + 92 * travel, 126.4 + 0.4 * sin(travel * 5 * .pi))
            sea.surf(-34 - 8 * travel, -18, 1.8, height: 1.5)
            let pen = sea.moved(0, 0, turn: -0.8 + 0.6 * sin(travel * 4 * .pi))
            pen.box(ink.pale, -17, -14, 34, 8)
            pen.box(ink.deep, -15.6, -13, 31.2, 4.6)
            for post in stride(from: -15.6, through: 15.6, by: 5.2) { pen.box(ink.pale, post - 0.5, -13.4, 1, 5.4) }
            pen.box(ink.accent, -15.6, -8.6, 31.2, 1.4)
            pen.shape(ink.pale, [(-20, -14), (-18.6, -16.2), (18.6, -16.2), (20, -14)])
            pen.box(ink.stone, -20, -14.2, 40, 0.9)
            pen.box(ink.pale, 5, -21.6, 9, 5.6)
            pen.box(ink.deep, 6.2, -20.6, 6.6, 3)
            pen.box(ink.ridge, 4, -22.4, 11, 1.1)
            pen.box(ink.ridge, 9, -27, 0.9, 4.8)
            pen.shape(ink.mid, [(-24, -6.4), (24, -6.4), (20.6, 1.6), (-20.6, 1.6)])
            pen.shape(ink.pale, [(-23.4, -5), (23.4, -5), (22.8, -3.6), (-22.8, -3.6)])
            for fender in [-15.0, -5.0, 5.0, 15.0] { pen.oval(ink.deep, fender, -1.6, 3, 3) }
            sea.surf(-22, 24, 2.4, height: 1.4)
            sea.surf(17, 27 + 1.6 * sin(travel * 9 * .pi), 2, height: 1.9)
        }
    }
#endif
