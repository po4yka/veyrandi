#if os(iOS)
    import SwiftUI

    enum NativeRussiaScene {
        static let fortress: NativeCountryDrawing = { context, ink in
            let stone = ink.pale.mix(with: ink.mid, by: 0.4)
            for (left, top, width) in [(182.0, 84.0, 20.0), (202.0, 76.0, 18.0), (52.0, 92.0, 18.0)] {
                context.fill(.box(left, top, width, 122 - top), with: .color(ink.pale))
                context.fill(
                    .polygon([
                        (left - 1, top), (left + 4, top - 6), (left + width - 4, top - 6), (left + width + 1, top),
                    ]),
                    with: .color(ink.roof))
                for opening in 0..<3 {
                    context.fill(.box(left + 3 + Double(opening) * 5.4, top + 5, 2.6, 5), with: .color(ink.mid))
                }
            }
            for (center, height) in [(82.0, 32.0), (91.0, 26.0), (170.0, 30.0), (178.0, 25.0)] {
                context.fill(
                    Path(ellipseIn: CGRect(x: center - 7, y: 122 - height, width: 14, height: height)),
                    with: .color(ink.leaf))
            }
            context.fill(.box(106, 84, 30, 22), with: .color(ink.pale))
            context.fill(.polygon([(103, 84), (110, 77), (136, 77), (136, 84)]), with: .color(ink.roof))
            for index in 0..<4 {
                context.fill(.box(109.5 + Double(index) * 6, 89, 2.4, 8), with: .color(ink.mid))
            }
            for (left, top, width) in [(130.0, 74.0, 18.0), (132.0, 60.0, 14.0), (134.5, 49.0, 9.0)] {
                context.fill(.box(left, top, width, 106 - top), with: .color(ink.pale))
                context.fill(.box(left + width * 0.62, top, width * 0.38, 106 - top), with: .color(stone))
                context.fill(.box(left - 1, top - 1.4, width + 2, 1.8), with: .color(ink.mid))
            }
            context.fill(.box(137.6, 64, 2.8, 6), with: .color(ink.deep))
            context.fill(.box(137.6, 80, 2.8, 8), with: .color(ink.deep))
            context.fill(.polygon([(135, 48), (138, 40), (139, 8), (140, 40), (143, 48)]), with: .color(ink.accent))
            context.fill(.polygon([(72, 122), (76, 103), (196, 103), (200, 122)]), with: .color(ink.slope))
            context.fill(.box(75, 102, 122, 2.4), with: .color(stone))
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(30, 132), (38, 117), (220, 117), (220, 132)]), with: .color(ink.mid))
            for (left, width) in [(38.0, 48.0), (188.0, 32.0)] {
                context.fill(.box(left, 101, width, 4), with: .color(ink.ridge))
                context.fill(.box(left, 97, width, 1), with: .color(ink.ridge))
                for post in 0...Int(width / 6) {
                    context.fill(.box(left + Double(post) * 6, 97, 0.8, 5), with: .color(ink.ridge))
                }
            }
            context.fill(.polygon([(38, 105), (86, 105), (86, 114), (62, 107), (38, 114)]), with: .color(ink.ridge))
            context.fill(.polygon([(188, 105), (220, 105), (220, 109), (188, 114)]), with: .color(ink.ridge))
            context.fill(.polygon([(88, 104), (92, 95), (118, 62), (120, 64), (101, 104)]), with: .color(ink.ridge))
            context.fill(.polygon([(190, 104), (186, 95), (160, 62), (158, 64), (177, 104)]), with: .color(ink.ridge))
            for left in [83.0, 177.0] {
                context.fill(.box(left, 100, 18, 22), with: .color(ink.ridge))
                context.fill(.box(left - 1.5, 98, 21, 3), with: .color(ink.pale))
                context.fill(.box(left - 1.5, 118, 21, 4), with: .color(ink.deep))
            }
        }

        static let quay: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (52.0, 123.0, 16.0), (112.0, 121.0, 20.0), (150.0, 125.0, 14.0), (200.0, 122.0, 14.0),
            ] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.pale))
            }
            context.fill(.box(0, 129, 220, 3), with: .color(ink.ground))
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 44 + 124 * travel
            context.fill(
                .polygon([(left, 119), (left + 34, 119), (left + 29, 127), (left + 4, 127)]), with: .color(ink.accent))
            context.fill(.box(left + 6, 113, 19, 6), with: .color(ink.pale))
            context.fill(.box(left + 5, 111.6, 21, 1.8), with: .color(ink.deep))
            for window in 0..<4 {
                context.fill(.box(left + 7.6 + Double(window) * 4.4, 114.6, 2.8, 2.6), with: .color(ink.deep))
            }
            context.fill(.box(left + 1, 121, 31.5, 1), with: .color(ink.pale))
        }
    }

    enum NativeUnitedStatesScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.fill(
                Path(ellipseIn: CGRect(x: 118, y: 34, width: 30, height: 30)),
                with: .color(ink.pale.mix(with: ink.mid, by: 0.15)))
            context.fill(.hill(90...300, peak: CGPoint(x: 206, y: 56)), with: .color(ink.slope))
            context.fill(.hill(36...190, peak: CGPoint(x: 106, y: 34)), with: .color(ink.mid))
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(30, 132), (40, 116), (220, 116), (220, 132)]), with: .color(ink.mid))
            var cables = Path()
            cables.move(to: CGPoint(x: 38, y: 97))
            cables.addQuadCurve(to: CGPoint(x: 86, y: 24), control: CGPoint(x: 72, y: 72))
            cables.addQuadCurve(to: CGPoint(x: 180, y: 24), control: CGPoint(x: 133, y: 156))
            cables.addQuadCurve(to: CGPoint(x: 220, y: 88), control: CGPoint(x: 192, y: 66))
            context.stroke(cables, with: .color(ink.roof), lineWidth: 1.6)
            for index in 1..<16 {
                let part = Double(index) / 16, rest = 1 - part
                let top = rest * rest * 24 + 2 * rest * part * 156 + part * part * 24
                context.fill(.box(86 + 94 * part - 0.35, top, 0.7, 97 - top), with: .color(ink.roof))
            }
            for index in 1..<6 {
                let part = Double(index) / 6, rest = 1 - part
                let place = rest * rest * 38 + 2 * rest * part * 72 + part * part * 86
                let top = rest * rest * 97 + 2 * rest * part * 72 + part * part * 24
                context.fill(.box(place - 0.35, top, 0.7, 97 - top), with: .color(ink.roof))
                let right = rest * rest * 180 + 2 * rest * part * 192 + part * part * 220
                let end = rest * rest * 24 + 2 * rest * part * 66 + part * part * 88
                context.fill(.box(right - 0.35, end, 0.7, 97 - end), with: .color(ink.roof))
            }
            for center in [86.0, 180.0] {
                context.fill(.box(center - 9, 112, 18, 10), with: .color(ink.ridge))
                for side in [-6.5, 3.0] {
                    context.fill(.box(center + side, 22, 3.5, 92), with: .color(ink.roof))
                    context.fill(.box(center + side - 0.8, 62, 5.1, 52), with: .color(ink.roof))
                }
                for (top, height) in [(24.0, 4.0), (42.0, 4.0), (60.0, 4.5), (79.0, 4.5)] {
                    context.fill(.box(center - 6, top, 12, height), with: .color(ink.roof))
                }
            }
            context.fill(.box(36, 96, 184, 4), with: .color(ink.roof))
            context.fill(.box(36, 100, 184, 1.4), with: .color(ink.ridge))
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([(152, 132), (170, 121), (192, 117), (206, 110), (220, 108), (220, 132)]),
                with: .color(ink.ridge))
            for (center, base, height) in [(196.0, 118.0, 20.0), (205.0, 114.0, 27.0), (214.0, 112.0, 22.0)] {
                context.fill(
                    .polygon([(center, base - height), (center + 5.5, base), (center - 5.5, base)]),
                    with: .color(ink.leaf))
            }
            for (left, top, width) in [(54.0, 123.0, 18.0), (112.0, 121.0, 22.0), (138.0, 125.0, 12.0)] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.pale))
            }
            context.fill(.box(0, 129, 220, 3), with: .color(ink.ground))
        }

        static func fog(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let banks = [(34.0, 106.0, 64.0, 62.0), (58.0, 99.0, 48.0, 74.0), (118.0, 110.0, 52.0, 50.0)]
            for (left, top, width, speed) in banks {
                context.fill(
                    Capsule().path(in: CGRect(x: left + speed * travel, y: top, width: width, height: 9)),
                    with: .color(ink.pale))
            }
        }
    }

    enum NativeGermanyScene {
        static let tower: NativeCountryDrawing = { context, ink in
            let blocks = [(62.0, 92.0, 18.0), (80.0, 80.0, 15.0), (98.0, 88.0, 20.0), (196.0, 70.0, 24.0)]
            for (left, top, width) in blocks {
                context.fill(.box(left, top, width, 132 - top), with: .color(ink.slope))
            }
            context.fill(.polygon([(125, 132), (128.4, 46), (131.6, 46), (135, 132)]), with: .color(ink.mid))
            context.fill(.polygon([(130, 46), (131.6, 46), (135, 132), (130, 132)]), with: .color(ink.ridge))
            context.fill(.box(128.8, 22, 2.4, 16), with: .color(ink.pale))
            for top in [22.0, 29.0] { context.fill(.box(128.8, top, 2.4, 3.6), with: .color(ink.roof)) }
            context.fill(.box(129.4, 7, 1.2, 15), with: .color(ink.roof))
            context.fill(Path(ellipseIn: CGRect(x: 119.5, y: 34, width: 21, height: 21)), with: .color(ink.mid))
            context.fill(.box(119.6, 43, 20.8, 3.4), with: .color(ink.pale))
        }

        static let gate: NativeCountryDrawing = { context, ink in
            let shade = ink.pale.mix(with: ink.mid, by: 0.4)
            context.fill(.box(151, 76, 58, 36), with: .color(shade))
            for index in 0..<5 {
                context.fill(.box(156.4 + Double(index) * 10.2, 78, 5.6, 34), with: .color(ink.ridge))
            }
            for index in 0..<6 {
                context.fill(.box(151.4 + Double(index) * 10.2, 76, 4.6, 36), with: .color(ink.pale))
            }
            context.fill(.box(148, 68, 64, 8), with: .color(ink.pale))
            context.fill(.box(147, 74.6, 66, 1.6), with: .color(ink.mid))
            context.fill(.polygon([(158, 68), (161, 61), (199, 61), (202, 68)]), with: .color(shade))
            context.fill(.box(172, 57.4, 17, 3.6), with: .color(ink.leaf))
            for left in [172.6, 176.6, 180.6, 184.6] {
                context.fill(
                    .polygon([(left, 57.6), (left + 0.6, 51), (left + 3, 52.6), (left + 3, 57.6)]),
                    with: .color(ink.leaf))
            }
            context.fill(.polygon([(185, 57), (187, 44), (189, 57)]), with: .color(ink.leaf))
            for (center, height) in [(66.0, 34.0), (78.0, 40.0), (92.0, 32.0), (143.0, 30.0), (217.0, 34.0)] {
                context.fill(
                    Path(ellipseIn: CGRect(x: center - 8, y: 116 - height, width: 16, height: height)),
                    with: .color(ink.leaf))
            }
        }

        static let viaduct: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(20, 132), (40, 110), (220, 110), (220, 132)]), with: .color(ink.ridge))
            context.fill(.box(39, 108.6, 181, 2.2), with: .color(ink.roof))
            for index in 0..<9 {
                let left = 50 + Double(index) * 19
                var arch = Path.box(left, 121, 13, 9)
                arch.addEllipse(in: CGRect(x: left, y: 114.5, width: 13, height: 13))
                context.fill(arch, with: .color(ink.deep))
            }
            context.fill(.box(0, 129, 220, 3), with: .color(ink.ground))
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 42 + 110 * travel
            for car in 0..<3 {
                let start = left + Double(car) * 21
                context.fill(.box(start, 97, 20, 10.5), with: .color(ink.accent))
                context.fill(.box(start, 104, 20, 3.5), with: .color(ink.roof))
                for window in 0..<3 {
                    context.fill(.box(start + 2 + Double(window) * 5.8, 99, 4.4, 3.6), with: .color(ink.deep))
                }
                context.fill(.box(start + 3, 107.4, 4, 1.6), with: .color(ink.deep))
                context.fill(.box(start + 13, 107.4, 4, 1.6), with: .color(ink.deep))
            }
        }
    }
#endif
