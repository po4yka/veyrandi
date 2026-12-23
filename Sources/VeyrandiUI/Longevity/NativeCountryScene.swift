#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCountryInk: Sendable {
        let deep: Color
        let mid: Color
        let pale: Color
        let roof: Color
        let leaf: Color
        let accent: Color

        init(palette: NativePalette) {
            deep = NativeContextCoverColor.deep.color(palette)
            mid = NativeContextCoverColor.mid.color(palette)
            pale = NativeContextCoverColor.pale.color(palette)
            roof = Color.orange.mix(with: .red, by: 0.5).mix(with: mid, by: 0.4)
            leaf = Color.green.mix(with: deep, by: 0.5)
            accent = Color.orange.mix(with: deep, by: 0.1)
        }

        var slope: Color { mid.mix(with: pale, by: 0.45) }
        var ridge: Color { mid.mix(with: deep, by: 0.55) }
    }

    enum NativeCountryScene: String, Sendable {
        case georgia
        case russia
        case unitedStates
        case germany
        case neutral

        static let size = CGSize(width: 220, height: 132)

        init(country: String) {
            self =
                switch country {
                case "GE": .georgia
                case "RU": .russia
                case "US": .unitedStates
                case "DE": .germany
                default: .neutral
                }
        }

        var layers: [NativeCountryDrawing] {
            switch self {
            case .georgia: [NativeGeorgiaScene.mountain, NativeGeorgiaScene.fortress, NativeGeorgiaScene.houses]
            case .russia: [NativeRussiaScene.fortress, NativeRussiaScene.bridge, NativeRussiaScene.quay]
            case .unitedStates:
                [NativeUnitedStatesScene.hills, NativeUnitedStatesScene.bridge, NativeUnitedStatesScene.shore]
            case .germany: [NativeGermanyScene.tower, NativeGermanyScene.gate, NativeGermanyScene.viaduct]
            case .neutral: [NativeNeutralScene.hills, NativeNeutralScene.field, NativeNeutralScene.trees]
            }
        }

        var movingLayer: Int? {
            switch self {
            case .georgia, .russia: 1
            case .germany: 2
            case .unitedStates, .neutral: nil
            }
        }
    }

    typealias NativeCountryDrawing = @Sendable (inout GraphicsContext, NativeCountryInk) -> Void

    private struct NativeCountryLayer: View {
        let ink: NativeCountryInk
        let draw: NativeCountryDrawing

        var body: some View {
            Canvas { [ink, draw] context, size in
                let scale = size.height / NativeCountryScene.size.height
                context.translateBy(x: size.width - NativeCountryScene.size.width * scale, y: 0)
                context.scaleBy(x: scale, y: scale)
                draw(&context, ink)
            }
        }
    }

    private struct NativeCountryTraveller: View, Animatable {
        let scene: NativeCountryScene
        let ink: NativeCountryInk
        var travel: Double

        var animatableData: Double {
            get { travel }
            set { travel = newValue }
        }

        var body: some View {
            let place = Motion.phase(Motion.settleTime(reaching: travel))
            NativeCountryLayer(ink: ink) { [scene] context, ink in
                switch scene {
                case .georgia: NativeGeorgiaScene.cable(&context, ink, place)
                case .russia: NativeRussiaScene.boat(&context, ink, place)
                case .unitedStates: NativeUnitedStatesScene.fog(&context, ink, place)
                case .germany: NativeGermanyScene.train(&context, ink, place)
                case .neutral: NativeNeutralScene.birds(&context, ink, place)
                }
            }
        }
    }

    struct NativeCountrySceneView: View {
        let scene: NativeCountryScene
        let ink: NativeCountryInk
        let raised: Bool
        let travel: Double
        let still: Bool

        var body: some View {
            GeometryReader { geometry in
                ZStack {
                    ForEach(Array(scene.layers.enumerated()), id: \.offset) { index, draw in
                        NativeCountryLayer(ink: ink, draw: draw)
                            .offset(y: raised || still ? 0 : geometry.size.height)
                            .animation(rise(index), value: raised)
                    }
                    NativeCountryTraveller(scene: scene, ink: ink, travel: still ? 0.6 : travel)
                        .offset(y: raised || still || scene.movingLayer == nil ? 0 : geometry.size.height)
                        .animation(rise(scene.movingLayer ?? 0), value: raised)
                        .opacity(raised || scene.movingLayer != nil ? 1 : 0)
                        .animation(still ? nil : Motion.fade, value: raised)
                }
                .opacity(raised || !still ? 1 : 0)
                .animation(still ? Motion.settle(Motion.reduced) : nil, value: raised)
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private func rise(_ index: Int) -> Animation? {
            guard !still else { return nil }
            guard raised else { return Motion.settle() }
            return Motion.settle(Motion.long).delay(Motion.seconds(Motion.stagger * 5) * Double(index))
        }
    }

    extension Path {
        static func polygon(_ points: [(Double, Double)]) -> Path {
            Path {
                $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }); $0.closeSubpath()
            }
        }

        static func box(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Path {
            Path(CGRect(x: left, y: top, width: width, height: height))
        }

        static func hill(_ span: ClosedRange<Double>, peak: CGPoint) -> Path {
            Path {
                $0.move(to: CGPoint(x: span.lowerBound, y: 132))
                $0.addQuadCurve(
                    to: CGPoint(x: span.upperBound, y: 132), control: CGPoint(x: peak.x, y: 132 - 2 * peak.y))
            }
        }
    }

    private enum NativeGeorgiaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (14, 132), (52, 92), (64, 96), (92, 56), (101, 58), (128, 14), (137, 9), (147, 20), (158, 40),
                    (170, 50), (184, 74), (204, 90), (220, 112), (220, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (137, 9), (147, 20), (158, 40), (170, 50), (184, 74), (204, 90), (220, 112), (220, 132),
                    (120, 132), (136, 100), (128, 78), (140, 52), (133, 32),
                ]), with: .color(ink.mid))
            context.fill(
                .polygon([
                    (92, 56), (101, 58), (128, 14), (137, 9), (147, 20), (158, 40), (170, 50), (175, 59), (164, 57),
                    (157, 66), (149, 52), (141, 63), (133, 50), (122, 66), (115, 55), (103, 71), (98, 62), (85, 66),
                ]), with: .color(ink.pale))
            context.fill(
                .polygon([
                    (137, 9), (147, 20), (158, 40), (170, 50), (175, 59), (164, 57), (157, 66), (149, 52),
                    (141, 63),
                    (139, 55), (140, 48), (133, 32),
                ]), with: .color(ink.pale.mix(with: ink.mid, by: 0.22)))
        }

        static let fortress: NativeCountryDrawing = { context, ink in
            var hill = Path()
            hill.move(to: CGPoint(x: 70, y: 132))
            hill.addCurve(
                to: CGPoint(x: 168, y: 80), control1: CGPoint(x: 112, y: 124), control2: CGPoint(x: 138, y: 84))
            hill.addCurve(
                to: CGPoint(x: 220, y: 88), control1: CGPoint(x: 188, y: 78), control2: CGPoint(x: 206, y: 82))
            hill.addLine(to: CGPoint(x: 220, y: 132))
            hill.closeSubpath()
            let stone = ink.pale.mix(with: ink.mid, by: 0.4)
            context.fill(.box(166, 70, 54, 16), with: .color(stone))
            for index in 0..<9 { context.fill(.box(166 + Double(index) * 6.2, 67, 3.4, 4), with: .color(stone)) }
            for (left, top, width) in [(160.0, 60.0, 13.0), (196.0, 56.0, 14.0)] {
                context.fill(.box(left, top, width, 90 - top), with: .color(ink.pale))
                context.fill(.box(left + width * 0.6, top, width * 0.4, 90 - top), with: .color(stone))
                for step in 0..<3 {
                    context.fill(
                        .box(left + Double(step) * width * 0.38, top - 3, width * 0.24, 4), with: .color(ink.pale))
                }
                context.fill(.box(left + 4, top + 8, 2, 5), with: .color(ink.deep))
            }
            context.fill(hill, with: .color(ink.ridge))
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for (center, height) in [(104.0, 22.0), (113.0, 30.0), (155.0, 36.0), (189.0, 40.0)] {
                context.fill(
                    Path(ellipseIn: CGRect(x: center - 4, y: 130 - height, width: 8, height: height + 6)),
                    with: .color(ink.leaf))
            }
            house(&context, ink, CGRect(x: 118, y: 103, width: 34, height: 29), floors: 1)
            house(&context, ink, CGRect(x: 159, y: 92, width: 26, height: 40), floors: 2)
            house(&context, ink, CGRect(x: 192, y: 104, width: 25, height: 28), floors: 1)
            context.fill(.box(0, 129, 220, 3), with: .color(ink.deep))
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, floors: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.fill(.box(left, top, width, 132 - top), with: .color(ink.pale))
            context.fill(
                .polygon([
                    (left - 3, top), (left + 5, top - 8), (left + width - 5, top - 8), (left + width + 3, top),
                ]), with: .color(ink.roof))
            for floor in 0..<floors {
                let base = top + 13 + Double(floor) * 13
                for opening in 0..<Int(width / 8) {
                    context.fill(
                        .box(left + 3.5 + Double(opening) * 8, base - 9, 3.6, 7), with: .color(ink.deep))
                }
                context.fill(.box(left - 3, base - 1, width + 6, 1.6), with: .color(ink.deep))
                context.fill(.box(left - 3, base - 5, width + 6, 0.8), with: .color(ink.deep))
                for post in 0...Int(width / 4) {
                    context.fill(.box(left - 2.4 + Double(post) * 4.4, base - 5, 0.7, 5), with: .color(ink.deep))
                }
            }
            context.fill(.box(left + width / 2 - 2.5, 121, 5, 11), with: .color(ink.deep))
        }

        static func cable(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let start = CGPoint(x: 30, y: 92), end = CGPoint(x: 160, y: 62), sag = CGPoint(x: 98, y: 88)
            var line = Path()
            line.move(to: start)
            line.addQuadCurve(to: end, control: sag)
            context.stroke(line, with: .color(ink.ridge), lineWidth: 0.9)
            context.fill(.polygon([(28.4, 90), (31.6, 90), (34, 130), (26, 130)]), with: .color(ink.ridge))
            let part = 0.1 + 0.75 * travel, rest = 1 - part
            let place = CGPoint(
                x: rest * rest * start.x + 2 * rest * part * sag.x + part * part * end.x,
                y: rest * rest * start.y + 2 * rest * part * sag.y + part * part * end.y)
            context.fill(.box(place.x - 0.5, place.y, 1, 5), with: .color(ink.ridge))
            context.fill(
                Capsule().path(in: CGRect(x: place.x - 8, y: place.y + 5, width: 16, height: 10)),
                with: .color(ink.accent))
            context.fill(.box(place.x - 5, place.y + 7, 4.4, 4), with: .color(ink.pale))
            context.fill(.box(place.x + 0.6, place.y + 7, 4.4, 4), with: .color(ink.pale))
        }
    }

    private enum NativeNeutralScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.fill(
                Path(ellipseIn: CGRect(x: 118, y: 30, width: 34, height: 34)),
                with: .color(ink.pale.mix(with: ink.mid, by: 0.15)))
            context.fill(.hill(96...290, peak: CGPoint(x: 186, y: 74)), with: .color(ink.slope))
            context.fill(.hill(20...190, peak: CGPoint(x: 104, y: 50)), with: .color(ink.mid))
        }

        static let field: NativeCountryDrawing = { context, ink in
            context.fill(.hill(70...330, peak: CGPoint(x: 200, y: 40)), with: .color(ink.ridge))
        }

        static let trees: NativeCountryDrawing = { context, ink in
            for (center, height) in [(88.0, 30.0), (146.0, 44.0), (161.0, 34.0), (210.0, 50.0)] {
                context.fill(.box(center - 0.9, 130 - height * 0.5, 1.8, height * 0.5), with: .color(ink.deep))
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: center - height * 0.26, y: 130 - height, width: height * 0.52, height: height * 0.72)
                    ),
                    with: .color(ink.leaf))
            }
            context.fill(.box(172, 114, 24, 18), with: .color(ink.pale))
            context.fill(.polygon([(169, 114), (184, 102), (199, 114)]), with: .color(ink.roof))
            context.fill(.box(181, 121, 6, 11), with: .color(ink.deep))
            context.fill(.box(0, 129, 220, 3), with: .color(ink.deep))
        }

        static func birds(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(18.0, 44.0), (32.0, 36.0), (40.0, 50.0)].enumerated() {
                let center = CGPoint(x: start.0 + 120 * travel, y: start.1 - 16 * travel)
                let lift = 2.6 + 1.6 * sin(travel * 38 + Double(index) * 1.7)
                var wing = Path()
                wing.move(to: CGPoint(x: center.x - 5, y: center.y - lift))
                wing.addQuadCurve(to: center, control: CGPoint(x: center.x - 2, y: center.y - lift))
                wing.addQuadCurve(
                    to: CGPoint(x: center.x + 5, y: center.y - lift),
                    control: CGPoint(x: center.x + 2, y: center.y - lift))
                context.stroke(wing, with: .color(ink.mid), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
    }
#endif
