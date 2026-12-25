#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var stone: Color { pale.mix(with: mid, by: 0.4) }
        var haze: Color { pale.mix(with: mid, by: 0.15) }
    }

    extension GraphicsContext {
        func ground(_ ink: NativeCountryInk) {
            fill(
                .box(0, NativeCountryScene.floor, NativeCountryScene.size.width, ink.line), with: .color(ink.ground))
        }

        func sun(_ center: CGPoint, radius: Double, _ ink: NativeCountryInk) {
            disc(center, radius, ink.haze)
        }

        func disc(_ center: CGPoint, _ radius: Double, _ color: Color) {
            fill(
                Path(
                    ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                ),
                with: .color(color))
        }

        func water(top: Double, from left: Double, _ ink: NativeCountryInk) {
            fill(.polygon([(left, 132), (left + 10, top), (220, top), (220, 132)]), with: .color(ink.mid))
            for (part, drop, width) in [(0.12, 0.3, 16.0), (0.42, 0.6, 20.0), (0.62, 0.25, 14.0), (0.84, 0.5, 15.0)] {
                fill(
                    .box(left + 10 + (200 - left) * part, top + (129 - top) * drop, width, 0.9), with: .color(ink.pale))
            }
        }

        func tree(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            fill(.box(center - 0.9, base - height * 0.5, 1.8, height * 0.5), with: .color(ink.deep))
            fill(
                Path(
                    ellipseIn: CGRect(
                        x: center - height * 0.26, y: base - height, width: height * 0.52, height: height * 0.72)),
                with: .color(ink.leaf))
        }

        func cypress(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            fill(
                Path(
                    ellipseIn: CGRect(
                        x: center - height * 0.12, y: base - height, width: height * 0.24, height: height * 1.1)),
                with: .color(ink.leaf))
        }

        func conifer(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            fill(.box(center - 0.8, base - height * 0.2, 1.6, height * 0.2), with: .color(ink.deep))
            for tier in 0..<3 {
                let top = base - height + Double(tier) * height * 0.24, half = height * (0.13 + 0.05 * Double(tier))
                fill(
                    .polygon([
                        (center, top), (center + half, top + height * 0.38), (center - half, top + height * 0.38),
                    ]),
                    with: .color(ink.leaf))
            }
        }

        func palm(_ center: Double, base: Double, height: Double, lean: Double = 4, _ ink: NativeCountryInk) {
            let crown = CGPoint(x: center + lean, y: base - height)
            var trunk = Path()
            trunk.move(to: CGPoint(x: center, y: base))
            trunk.addQuadCurve(to: crown, control: CGPoint(x: center, y: base - height * 0.6))
            stroke(trunk, with: .color(ink.deep), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            let reach = max(height * 0.34, 7)
            for (side, drop, lift) in [
                (-1.0, 0.42, 0.42), (-0.86, -0.1, 0.5), (1.0, 0.42, 0.42), (0.86, -0.1, 0.5), (-0.4, 0.62, 0.1),
                (0.4, 0.62, 0.1),
            ] {
                let tip = CGPoint(x: crown.x + side * reach, y: crown.y + drop * reach)
                var frond = Path()
                frond.move(to: crown)
                frond.addQuadCurve(
                    to: tip, control: CGPoint(x: crown.x + side * reach * 0.5, y: crown.y - lift * reach))
                frond.addQuadCurve(to: crown, control: CGPoint(x: crown.x + side * reach * 0.4, y: crown.y + 1.4))
                fill(frond, with: .color(ink.leaf))
            }
        }

        func wall(_ frame: CGRect, _ ink: NativeCountryInk) {
            fill(Path(frame), with: .color(ink.pale))
            fill(
                .box(frame.maxX - frame.width * 0.36, frame.minY, frame.width * 0.36, frame.height),
                with: .color(ink.stone))
        }

        func windows(_ frame: CGRect, columns: Int, rows: Int, _ color: Color) {
            let width = frame.width / Double(columns), height = frame.height / Double(rows)
            for row in 0..<rows {
                for column in 0..<columns {
                    fill(
                        .box(
                            frame.minX + (Double(column) + 0.25) * width, frame.minY + (Double(row) + 0.2) * height,
                            width * 0.5, height * 0.6), with: .color(color))
                }
            }
        }

        func gable(_ frame: CGRect, height: Double, _ color: Color) {
            fill(
                .polygon([
                    (frame.minX - 2.5, frame.minY), (frame.midX, frame.minY - height), (frame.maxX + 2.5, frame.minY),
                ]), with: .color(color))
        }

        func hip(_ frame: CGRect, height: Double, _ color: Color) {
            fill(
                .polygon([
                    (frame.minX - 2.5, frame.minY), (frame.minX + 4, frame.minY - height),
                    (frame.maxX - 4, frame.minY - height), (frame.maxX + 2.5, frame.minY),
                ]), with: .color(color))
        }

        func dome(_ center: Double, base: Double, width: Double, height: Double, _ color: Color) {
            var shell = Path()
            shell.move(to: CGPoint(x: center - width / 2, y: base))
            shell.addCurve(
                to: CGPoint(x: center, y: base - height),
                control1: CGPoint(x: center - width * 0.56, y: base - height * 0.62),
                control2: CGPoint(x: center - width * 0.24, y: base - height * 0.88))
            shell.addCurve(
                to: CGPoint(x: center + width / 2, y: base),
                control1: CGPoint(x: center + width * 0.24, y: base - height * 0.88),
                control2: CGPoint(x: center + width * 0.56, y: base - height * 0.62))
            fill(shell, with: .color(color))
        }

        func arches(_ frame: CGRect, count: Int, _ color: Color) {
            let step = frame.width / Double(count), width = step * 0.62
            for index in 0..<count {
                let left = frame.minX + step * Double(index) + (step - width) / 2
                var opening = Path.box(left, frame.minY + width / 2, width, frame.height - width / 2)
                opening.addEllipse(in: CGRect(x: left, y: frame.minY, width: width, height: width))
                fill(opening, with: .color(color))
            }
        }

        func cloud(_ left: Double, _ top: Double, width: Double, _ ink: NativeCountryInk) {
            for (part, drop, share) in [(0.0, 4.0, 1.0), (0.2, 0.0, 0.5)] {
                fill(
                    Capsule().path(in: CGRect(x: left + width * part, y: top + drop, width: width * share, height: 7)),
                    with: .color(ink.haze))
            }
        }
    }

    enum NativeCountryTraffic {
        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            let left = place.x, base = place.y
            context.fill(
                .polygon([(left, base - 8), (left + 34, base - 8), (left + 29, base), (left + 4, base)]),
                with: .color(ink.accent))
            context.fill(.box(left + 6, base - 14, 19, 6), with: .color(ink.pale))
            context.fill(.box(left + 5, base - 15.4, 21, 1.8), with: .color(ink.deep))
            context.windows(
                CGRect(x: left + 7, y: base - 13.4, width: 17, height: 4), columns: 4, rows: 1, ink.deep)
        }

        static func sail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            let left = place.x, base = place.y
            context.fill(
                .polygon([(left, base - 5), (left + 24, base - 5), (left + 19, base), (left + 4, base)]),
                with: .color(ink.accent))
            context.fill(.box(left + 11.4, base - 30, 1, 25), with: .color(ink.deep))
            context.fill(
                .polygon([(left + 13.4, base - 29), (left + 23, base - 7), (left + 13.4, base - 7)]),
                with: .color(ink.pale))
            context.fill(
                .polygon([(left + 10.4, base - 25), (left + 10.4, base - 7), (left + 3, base - 7)]),
                with: .color(ink.stone))
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            for car in 0..<3 {
                let start = place.x + Double(car) * 21, top = place.y - 12
                context.fill(.box(start, top, 20, 10.5), with: .color(ink.accent))
                context.fill(.box(start, top + 7, 20, 3.5), with: .color(ink.roof))
                context.windows(
                    CGRect(x: start + 1.4, y: top + 1, width: 17.4, height: 6), columns: 3, rows: 1, ink.deep)
                context.fill(.box(start + 3, top + 10.4, 4, 1.6), with: .color(ink.deep))
                context.fill(.box(start + 13, top + 10.4, 4, 1.6), with: .color(ink.deep))
            }
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            let left = place.x, base = place.y
            context.fill(.box(left, base - 14, 30, 12), with: .color(ink.accent))
            context.windows(
                CGRect(x: left + 1.5, y: base - 13, width: 27, height: 6.5), columns: 4, rows: 1, ink.deep)
            for wheel in [7.0, 23.0] { context.disc(CGPoint(x: left + wheel, y: base - 2), 2.2, ink.deep) }
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            context.fill(
                .polygon([
                    (place.x - 8, place.y + 5), (place.x + 8, place.y + 5), (place.x + 2.6, place.y + 15),
                    (place.x - 2.6, place.y + 15),
                ]), with: .color(ink.accent))
            context.disc(place, 10, ink.accent)
            context.fill(
                Path(ellipseIn: CGRect(x: place.x - 4, y: place.y - 10, width: 8, height: 20)), with: .color(ink.pale))
            context.fill(.box(place.x - 2.6, place.y + 18, 5.2, 4), with: .color(ink.deep))
        }

        static func birds(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeNeutralScene.birds(&context, ink, travel)
        }
    }
#endif
