#if os(iOS)
    import SwiftUI

    enum NativeIsraelScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(46, 138), (72, 100), (106, 94), (160, 93.4), (234, 93.4), (244, 138)]),
                (ink.mid, [(52, 138), (80, 105), (120, 100), (234, 99), (244, 138)]),
            ])
            context.middleEastSwell(
                ink.pale,
                [[84, 100.6, 12], [108, 107, 14], [150, 104, 12], [186, 108, 14], [206, 101, 10], [78, 110, 12]],
                height: 1.3)
            context.middleEastMold([
                (ink.pale, [(56, 138), (74, 116.6), (108, 113), (150, 114), (234, 112), (244, 138)])
            ])
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            context.middleEastMold([
                (tone.shade, [(56, 138), (80, 118.6), (124, 116), (180, 118), (234, 116), (244, 138)])
            ])
            let bays: [(Double, Double)] = [(100, 13), (117, 15.4), (137, 18.4), (161, 22), (189.6, 27)]
            let wall = Path.polygon([
                (88, 121), (89, 106), (86, 98), (91, 92), (90, 86), (97, 84.6), (99, 80), (107, 79), (109, 76),
                (224, 46), (224, 128), (150, 126),
            ])
            var holes = Path()
            for bay in bays { holes.addPath(opening(bay)) }
            context.middleEastInside(wall.subtracting(holes), tone.base) { inner in
                courses(inner, tone)
                inner.middleEastPaint([
                    (tone.light, [(84, 80), (107, 76), (224, 43), (224, 49.6), (109, 79.6), (99, 83.6)])
                ])
                inner.middleEastPaint([
                    (tone.shade, [(84, 88), (110, 82.4), (224, 53), (224, 55.4), (110, 84.2), (84, 90)])
                ])
                for bay in bays { ring(inner, bay, tone) }
            }
            for bay in bays {
                let depth = bay.1 * 0.24
                let shade = opening(bay).subtracting(opening(bay).offsetBy(dx: depth, dy: 0))
                context.fill(shade, with: .color(tone.dark))
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand, green = ink.middleEastGreen
            context.middleEastMold([
                (tone.base, [(10, 138), (42, 126), (84, 119.6), (126, 121.6), (176, 125), (234, 122), (244, 138)]),
                (tone.light, [(30, 134), (56, 125.6), (88, 121), (116, 123), (96, 126), (62, 129.6)]),
            ])
            for (left, top, width) in [
                (78.0, 118.0, 9.0), (88.0, 121.0, 11.0), (101.6, 122.0, 7.0), (83.0, 113.6, 7.0),
            ] {
                context.middleEastPaint([
                    (
                        tone.light,
                        [(left, top), (left + 1.6, top - 2), (left + width + 1.6, top - 2), (left + width, top)]
                    ),
                    (tone.shade, [(left, top), (left + width, top), (left + width, top + 4.6), (left, top + 4.6)]),
                    (
                        tone.dark,
                        [
                            (left + width, top), (left + width + 1.6, top - 2), (left + width + 1.6, top + 2.6),
                            (left + width, top + 4.6),
                        ]
                    ),
                ])
            }
            context.middleEastSwell(tone.shade, [[120, 128, 24], [156, 128.4, 26], [64, 129, 20]], height: 1.2)
            for (center, size) in [(178.0, 1.0), (188.0, 1.3), (212.0, 1.2), (133.0, 0.9)] {
                let place = context.middleEastPlaced(center, 129.8, scale: size)
                for lean in [-6.0, -3.2, 0, 3.2, 6] {
                    place.middleEastPaint([
                        (
                            lean == 0 ? green.light : green.shade,
                            [(-1.2 + lean * 0.2, 0), (lean, -11 + abs(lean) * 0.7), (1.2 + lean * 0.2, 0)]
                        )
                    ])
                }
                place.middleEastMold([(ink.pale, [(-1.6, -13), (0, -15), (1.8, -13), (0.2, -11)])])
            }
            context.ground(ink)
        }

        static func hoopoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var place = context.middleEastPlaced(
                23 + 40 * NativeMiddleEastWing.glide(travel), 100 - 44 * travel - 5 * sin(travel * .pi * 3), scale: 0.98
            )
            place.rotate(by: .degrees(-14 + 12 * travel))
            NativeMiddleEastFlyers.hoopoe(place, ink, NativeMiddleEastWing.beat(travel, count: 7.5))
        }

        private static func opening(_ bay: (Double, Double)) -> Path {
            let radius = bay.1 / 2, spring = 98 + (bay.0 - 100) * 0.03, center = bay.0 + radius
            return Path { path in
                path.move(to: CGPoint(x: bay.0, y: 132))
                path.addLine(to: CGPoint(x: bay.0, y: spring))
                path.addArc(
                    center: CGPoint(x: center, y: spring), radius: radius, startAngle: .degrees(180),
                    endAngle: .degrees(0), clockwise: false)
                path.addLine(to: CGPoint(x: bay.0 + bay.1, y: 132))
                path.closeSubpath()
            }
        }

        private static func ring(_ inner: GraphicsContext, _ bay: (Double, Double), _ tone: NativeMiddleEastTone) {
            let radius = bay.1 / 2, depth = 2 + bay.1 * 0.13, spring = 98 + (bay.0 - 100) * 0.03,
                center = bay.0 + radius
            for index in 0..<9 {
                let first = Double.pi * (Double(index) + 0.08) / 9, last = Double.pi * (Double(index) + 0.92) / 9
                let far = radius + depth
                inner.middleEastPaint([
                    (
                        index.isMultiple(of: 2) ? tone.light : tone.shade,
                        [
                            (center - cos(first) * radius, spring - sin(first) * radius),
                            (center - cos(first) * far, spring - sin(first) * far),
                            (center - cos(last) * far, spring - sin(last) * far),
                            (center - cos(last) * radius, spring - sin(last) * radius),
                        ]
                    )
                ])
            }
            inner.middleEastBoxes(
                tone.light, [[bay.0 - depth, spring, depth, 1.8], [bay.0 + bay.1, spring, depth, 1.8]])
        }

        private static func courses(_ inner: GraphicsContext, _ tone: NativeMiddleEastTone) {
            for (left, top, width) in [
                (112.0, 88.0, 6.0), (128.0, 82.0, 7.0), (146.0, 79.0, 8.0), (170.0, 69.0, 9.0), (186.0, 73.0, 8.0),
                (206.0, 63.0, 10.0),
                (214.0, 72.0, 9.0), (155.0, 73.0, 6.0), (96.0, 94.0, 5.0), (157.0, 108.0, 3.4), (184.6, 110.0, 4.0),
                (218.0, 104.0, 6.0),
                (133.4, 108.0, 2.8), (217.6, 116.0, 5.0),
            ] { inner.middleEastBoxes(tone.shade, [[left, top, width, 2.6]]) }
        }
    }
#endif
