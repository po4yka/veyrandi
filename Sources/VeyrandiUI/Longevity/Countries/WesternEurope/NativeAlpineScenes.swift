#if os(iOS)
    import SwiftUI

    enum NativeSwitzerlandScene {
        static let matterhorn: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone, [(44, 122), (58, 108), (72, 98), (82, 88), (92, 94), (110, 122)])
            context.westernEuropeShape(
                ink.pale,
                [
                    (62, 122), (82, 102), (97, 91), (109, 77), (119, 62), (128, 46), (137, 31), (145, 17), (151, 10),
                    (157, 8), (156, 28), (150, 48), (156, 72), (154, 96), (162, 122),
                ])
            context.westernEuropeShape(
                ink.slope,
                [
                    (157, 8), (161, 12), (161, 22), (166, 31), (166, 39), (175, 51), (182, 63), (192, 77), (206, 90),
                    (220, 100), (220, 122), (162, 122), (154, 96), (156, 72), (150, 48), (156, 28),
                ])
            for shape: [(Double, Double)] in [
                [(145, 17), (151, 10), (152, 22), (146, 34), (140, 40), (137, 31)],
                [(128, 46), (134, 42), (144, 48), (138, 60), (126, 70), (118, 80), (112, 74), (119, 62)],
                [(146, 62), (152, 60), (151, 78), (142, 92), (128, 102), (134, 84)],
                [(97, 91), (109, 86), (116, 92), (106, 106), (92, 110)],
            ] {
                context.westernEuropeShape(ink.stone, shape)
            }
            for shape: [(Double, Double)] in [
                [(161, 12), (161, 22), (166, 31), (166, 39), (160, 44), (156, 28), (157, 14)],
                [(166, 46), (175, 51), (182, 63), (192, 77), (180, 78), (168, 62)],
                [(158, 70), (168, 82), (172, 104), (162, 112), (157, 94)],
            ] {
                context.westernEuropeShape(ink.mid, shape)
            }
            context.westernEuropeShape(ink.pale, [(158, 54), (166, 62), (178, 82), (194, 92), (176, 94), (164, 76)])
        }

        static let alp: NativeCountryDrawing = { context, ink in
            context.fill(.hill(96...320, peak: CGPoint(x: 210, y: 46)), with: .color(ink.leaf))
            context.fill(
                .hill(36...210, peak: CGPoint(x: 110, y: 32)), with: .color(ink.leaf.mix(with: ink.deep, by: 0.25)))
            for (center, base, height) in [
                (88.0, 106.0, 18.0), (97.0, 104.0, 24.0), (106.0, 104.0, 19.0), (143.0, 104.0, 26.0),
                (151.0, 101.0, 21.0), (214.0, 92.0, 27.0),
            ] {
                context.conifer(center, base: base, height: height, ink)
            }
            chalet(&context, ink, CGRect(x: 168, y: 78, width: 34, height: 26))
        }

        private static func chalet(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let wood = ink.westernEuropeBrown, dark = ink.westernEuropeTar
            context.fill(Path(frame), with: .color(wood))
            context.fill(.box(frame.minX, frame.maxY - 9, frame.width, 10), with: .color(ink.pale))
            context.westernEuropeShape(
                wood, [(frame.minX, frame.minY), (frame.midX, frame.minY - 11), (frame.maxX, frame.minY)])
            context.westernEuropeLine(
                dark, 2.8,
                [
                    (frame.minX - 5, frame.minY + 2), (frame.midX, frame.minY - 12), (frame.maxX + 5, frame.minY + 2),
                ])
            context.windows(
                CGRect(x: frame.minX + 2, y: frame.minY + 1, width: frame.width - 4, height: 9), columns: 4, rows: 1,
                ink.pale)
            context.fill(.box(frame.midX - 2.4, frame.minY - 6.6, 4.8, 4.6), with: .color(ink.pale))
            context.fill(.box(frame.minX - 2, frame.minY + 10, frame.width + 4, 4.6), with: .color(dark))
            context.fill(.box(frame.minX, frame.minY + 9.4, frame.width, 1.8), with: .color(ink.roof))
            context.windows(
                CGRect(x: frame.minX + 2, y: frame.maxY - 8, width: frame.width - 4, height: 7.6), columns: 3, rows: 1,
                ink.deep)
        }

        static let track: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.ridge, [(14, 132), (30, 126), (220, 107), (220, 132)])
            context.westernEuropeShape(ink.stone, [(24, 128.2), (30, 126), (220, 107), (220, 109.4)])
            for index in 0..<5 {
                let left = 118 + Double(index) * 21, top = 121.4 - (left - 80) * 0.1
                var arch = Path.box(left, top + 5, 13, 132 - top)
                arch.addEllipse(in: CGRect(x: left, y: top, width: 13, height: 11))
                context.fill(arch, with: .color(ink.deep))
            }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 76 * travel, y: 125.2 - 7.6 * travel)
            local.rotate(by: .radians(-0.0998))
            for car in 0..<2 {
                let left = Double(car) * 26
                local.westernEuropePlate(CGRect(x: left, y: -15, width: 25, height: 12.6), cut: 1.3, ink.roof)
                local.fill(.box(left, -6.4, 25, 1.8), with: .color(ink.pale))
                local.windows(CGRect(x: left + 1, y: -14, width: 23, height: 7), columns: 4, rows: 1, ink.deep)
                local.fill(.box(left + 1, -16, 23, 1.6), with: .color(ink.accent))
                for wheel in [5.0, 20.0] { local.disc(CGPoint(x: left + wheel, y: -2), 1.9, ink.deep) }
            }
        }
    }

    enum NativeAustriaScene {
        static let church: NativeCountryDrawing = { context, ink in
            for left in [54.0, 102.0] {
                let frame = CGRect(x: left, y: 96, width: 14, height: 26)
                context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
                context.hip(frame, height: 7, ink.ridge)
                context.arches(CGRect(x: left + 3, y: 104, width: 8, height: 14), count: 1, ink.ridge)
            }
            context.westernEuropeTower(CGRect(x: 72, y: 76, width: 26, height: 20), light: ink.pale, shade: ink.stone)
            context.arches(CGRect(x: 73, y: 80, width: 24, height: 13), count: 4, ink.ridge)
            context.fill(.box(70.4, 75, 29.2, 2), with: .color(ink.mid))
            context.dome(85, base: 75, width: 28, height: 20, ink.leaf)
            context.fill(.box(82.4, 50, 5.2, 6), with: .color(ink.pale))
            context.dome(85, base: 50, width: 6.6, height: 4.4, ink.leaf)
            context.disc(CGPoint(x: 85, y: 44.6), 1.3, ink.accent)
            context.westernEuropeTower(CGRect(x: 72, y: 95, width: 26, height: 27), light: ink.pale, shade: ink.stone)
            context.fill(.box(75, 104, 20, 18), with: .color(ink.ridge))
            for index in 0..<5 { context.fill(.box(75 + Double(index) * 4.4, 104, 2.4, 18), with: .color(ink.pale)) }
            context.westernEuropeShape(ink.pale, [(72, 104), (85, 96), (98, 104)])
            context.westernEuropeShape(ink.stone, [(77, 103), (85, 98), (93, 103)])
            for left in [65.0, 99.4] {
                context.fill(.box(left, 78, 5.6, 44), with: .color(ink.pale))
                for step in 0..<7 {
                    let top = 83 + Double(step) * 5.6
                    context.westernEuropeLine(ink.mid, 0.9, [(left + 0.6, top + 2.4), (left + 5, top)])
                }
                context.fill(.box(left - 1, 76.4, 7.6, 2.4), with: .color(ink.stone))
                context.dome(left + 2.8, base: 76.4, width: 5.6, height: 5, ink.accent)
            }
        }

        static let wheel: NativeCountryDrawing = { context, ink in
            let hub = CGPoint(x: 164, y: 58)
            for (foot, width) in [(140.0, 3.0), (188.0, 3.0), (152.0, 1.6), (176.0, 1.6)] {
                context.westernEuropeLine(ink.ridge, width, [(hub.x, hub.y), (foot, 124)])
            }
            for (left, top, width) in [(152.6, 90.0, 22.8), (146.6, 106.0, 34.8)] {
                context.fill(.box(left, top, width, 1.8), with: .color(ink.ridge))
            }
            for step in 0..<30 {
                let angle = Double(step) * .pi / 15, next = angle + .pi / 15
                let inner = step % 2 == 0 ? 41.0 : 46.0, outer = step % 2 == 0 ? 46.0 : 41.0
                context.westernEuropeLine(
                    ink.mid, 0.8,
                    [
                        (hub.x + cos(angle) * inner, hub.y + sin(angle) * inner),
                        (hub.x + cos(next) * outer, hub.y + sin(next) * outer),
                    ])
                if step % 2 == 0 {
                    context.westernEuropeLine(
                        ink.mid, 0.8, [(hub.x, hub.y), (hub.x + cos(angle) * 46, hub.y + sin(angle) * 46)])
                }
            }
            for radius in [41.0, 46.0] {
                context.stroke(
                    Path(
                        ellipseIn: CGRect(x: hub.x - radius, y: hub.y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(ink.ridge), lineWidth: 1.5)
            }
            context.disc(hub, 4, ink.deep)
            context.disc(hub, 1.8, ink.accent)
        }

        static let park: NativeCountryDrawing = { context, ink in
            let pavilion = CGRect(x: 146, y: 117, width: 36, height: 14)
            context.westernEuropeTower(
                pavilion, light: ink.westernEuropeSand, shade: ink.westernEuropeSand.mix(with: ink.mid, by: 0.35))
            context.hip(pavilion, height: 5, ink.roof)
            context.arches(CGRect(x: 148, y: 120, width: 32, height: 11), count: 5, ink.deep)
            for (center, height) in [(50.0, 18.0), (122.0, 21.0), (131.0, 28.0), (204.0, 32.0), (216.0, 25.0)] {
                context.tree(center, base: 130, height: height, ink)
            }
            context.fill(.box(56, 122, 54, 8), with: .color(ink.leaf))
            context.ground(ink)
        }

        static func cabins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for index in 0..<15 {
                let angle = (Double(index) * 24 + 144 * travel - 90) * .pi / 180
                let left = 164 + cos(angle) * 46, top = 58 + sin(angle) * 46
                context.westernEuropePlate(CGRect(x: left - 5, y: top - 2, width: 10, height: 7.4), cut: 0.7, ink.roof)
                context.fill(.box(left - 5.6, top - 2.8, 11.2, 1.6), with: .color(ink.deep))
                context.windows(
                    CGRect(x: left - 4.6, y: top - 0.8, width: 9.2, height: 4), columns: 3, rows: 1, ink.pale)
            }
        }
    }

    enum NativeLiechtensteinScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            let outline: [(Double, Double)] = [
                (56, 122), (76, 96), (92, 76), (102, 58), (108, 62), (117, 40), (123, 47), (132, 28), (138, 36),
                (146, 20), (154, 34), (166, 42), (180, 40), (196, 52), (208, 48), (220, 58), (220, 122),
            ]
            context.westernEuropeShape(ink.stone, outline)
            for shape: [(Double, Double)] in [
                [(102, 58), (108, 62), (112, 84), (104, 104), (98, 84)],
                [(117, 40), (123, 47), (126, 72), (120, 98), (114, 70)],
                [(132, 28), (138, 36), (140, 60), (134, 84), (130, 54)],
                [(146, 20), (154, 34), (166, 42), (180, 40), (196, 52), (208, 48), (220, 58), (220, 100), (150, 100)],
            ] {
                context.westernEuropeShape(ink.slope, shape)
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            var hill = Path()
            hill.move(to: CGPoint(x: 44, y: 132))
            hill.addCurve(
                to: CGPoint(x: 138, y: 82), control1: CGPoint(x: 86, y: 122), control2: CGPoint(x: 112, y: 88))
            hill.addQuadCurve(to: CGPoint(x: 220, y: 74), control: CGPoint(x: 180, y: 76))
            hill.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(hill, with: .color(ink.leaf.mix(with: ink.deep, by: 0.25)))
            for (center, base, height) in [(108.0, 100.0, 16.0), (117.0, 96.0, 20.0), (214.0, 80.0, 24.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            let keep = CGRect(x: 166, y: 40, width: 19, height: 40)
            context.westernEuropeTower(keep, light: ink.pale, shade: ink.stone)
            context.hip(keep, height: 9, ink.roof)
            context.windows(CGRect(x: 168, y: 43, width: 14, height: 6), columns: 3, rows: 1, ink.deep)
            let wing = CGRect(x: 140, y: 56, width: 28, height: 26)
            context.westernEuropeTower(wing, light: ink.pale, shade: ink.stone)
            context.gable(wing, height: 11, ink.roof)
            context.windows(CGRect(x: 142, y: 59, width: 22, height: 14), columns: 4, rows: 2, ink.deep)
            for (left, top, width) in [(127.0, 66.0, 17.0), (183.0, 58.0, 25.0)] {
                context.westernEuropeTower(
                    CGRect(x: left, y: top, width: width, height: 90 - top), light: ink.pale, shade: ink.stone)
                context.westernEuropeShape(
                    ink.roof, [(left - 2, top), (left + width / 2, top - width * 0.5), (left + width + 2, top)])
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 6), columns: 3, rows: 1, ink.deep)
            }
            context.westernEuropeShape(
                ink.stone,
                [
                    (116, 104), (122, 92), (126, 84), (142, 80), (184, 80), (210, 82), (216, 92), (208, 98), (198, 94),
                    (188, 101), (176, 95), (164, 103), (152, 96), (140, 105), (130, 98),
                ])
            for shape: [(Double, Double)] in [
                [(142, 80), (152, 81), (152, 96), (140, 105), (138, 92)],
                [(168, 80), (180, 80), (188, 101), (176, 95)],
                [(198, 81), (210, 82), (216, 92), (208, 98), (198, 94)],
            ] {
                context.westernEuropeShape(ink.mid, shape)
            }
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.leaf, [(16, 132), (60, 118), (120, 110), (220, 104), (220, 132)])
            for index in 0..<9 {
                let left = 128 + Double(index) * 11
                context.westernEuropeLine(
                    ink.westernEuropeMeadow, 2.2, [(left, 122), (left + 7, 111 - Double(index) * 0.5)])
            }
            let red = CGRect(x: 92, y: 98, width: 20, height: 24)
            context.fill(Path(red), with: .color(ink.roof))
            for step in 0..<4 {
                let inset = Double(step) * 2.6
                context.fill(
                    .box(92 + inset, 95.4 - Double(step) * 3, 20 - inset * 2, 3.4), with: .color(ink.roof))
            }
            context.windows(CGRect(x: 93, y: 99, width: 18, height: 15), columns: 3, rows: 2, ink.pale)
            context.fill(.box(99.6, 114, 5, 8), with: .color(ink.deep))
            context.westernEuropeTower(CGRect(x: 72, y: 106, width: 20, height: 16), light: ink.pale, shade: ink.stone)
            context.hip(CGRect(x: 72, y: 106, width: 20, height: 16), height: 6, ink.ridge)
            context.windows(CGRect(x: 73, y: 108, width: 18, height: 8), columns: 3, rows: 1, ink.deep)
            context.westernEuropeShape(ink.slope, [(18, 132), (34, 121), (220, 121), (220, 132)])
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 38 + 100 * travel
            NativeCountryTraffic.bus(&context, ink, CGPoint(x: left, y: 129))
            context.fill(.box(left, 118.6, 30, 1.6), with: .color(ink.pale))
            context.fill(.box(left + 2, 113.8, 22, 1.4), with: .color(ink.deep))
        }
    }
#endif
