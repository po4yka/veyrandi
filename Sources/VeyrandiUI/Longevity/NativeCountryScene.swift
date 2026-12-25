#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCountryInk: Sendable {
        let deep: Color
        let ground: Color
        let mid: Color
        let pale: Color
        let roof: Color
        let leaf: Color
        let accent: Color
        let line: Double

        init(palette: NativePalette, dark: Bool, line: Double) {
            let cover = NativeContextCoverColor.deep.color(palette)
            mid = NativeContextCoverColor.mid.color(palette)
            deep = dark ? cover.mix(with: mid, by: 0.4) : cover
            ground = dark ? mid : cover
            pale = NativeContextCoverColor.pale.color(palette)
            roof = Color("SceneRoof", bundle: .presentation)
            leaf = Color("SceneLeaf", bundle: .presentation)
            accent = Color("SceneAccent", bundle: .presentation)
            self.line = line
        }

        var slope: Color { mid.mix(with: pale, by: 0.45) }
        var ridge: Color { mid.mix(with: deep, by: 0.55) }
    }

    struct NativeCountryScene: Sendable {
        let layers: [NativeCountryDrawing]
        let movingLayer: Int
        let traveller: NativeCountryTravel

        static let size = CGSize(width: 220, height: 132)
        static let floor = 129.0

        static let neutral = NativeCountryScene(
            layers: [NativeNeutralScene.hills, NativeNeutralScene.field, NativeNeutralScene.trees], movingLayer: 2,
            traveller: NativeNeutralScene.flock)

        static let first: [String: NativeCountryScene] = [
            "GE": NativeCountryScene(
                layers: [NativeGeorgiaScene.mountain, NativeGeorgiaScene.fortress, NativeGeorgiaScene.town],
                movingLayer: 1, traveller: NativeGeorgiaScene.cable),
            "RU": NativeCountryScene(
                layers: [NativeRussiaScene.fortress, NativeRussiaScene.bridge, NativeRussiaScene.quay], movingLayer: 1,
                traveller: NativeRussiaScene.boat),
            "US": NativeCountryScene(
                layers: [
                    NativeUnitedStatesScene.headlands, NativeUnitedStatesScene.bridge, NativeUnitedStatesScene.shore,
                ],
                movingLayer: 1, traveller: NativeUnitedStatesScene.sloop),
            "DE": NativeCountryScene(
                layers: [NativeGermanyScene.cathedral, NativeGermanyScene.gate, NativeGermanyScene.viaduct],
                movingLayer: 2,
                traveller: NativeGermanyScene.train),
        ]
    }

    typealias NativeCountryDrawing = @Sendable (inout GraphicsContext, NativeCountryInk) -> Void
    typealias NativeCountryTravel = @Sendable (inout GraphicsContext, NativeCountryInk, Double) -> Void

    private struct NativeCountryLayer: View {
        let ink: NativeCountryInk
        let draw: NativeCountryDrawing

        var body: some View {
            Canvas { [ink, draw] context, size in
                let scale = size.height / NativeCountryScene.size.height
                context.translateBy(
                    x: size.width - NativeCountryScene.size.width * scale,
                    y: size.height - (NativeCountryScene.floor + ink.line) * scale)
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
            NativeCountryLayer(ink: ink) { [scene] context, ink in scene.traveller(&context, ink, place) }
        }
    }

    struct NativeCountrySceneView: View {
        let scene: NativeCountryScene
        let ink: NativeCountryInk
        let raised: Bool
        let travel: Double
        let still: Bool

        var body: some View {
            ZStack {
                ForEach(Array(scene.layers.enumerated()), id: \.offset) { index, draw in
                    lifted(NativeCountryLayer(ink: ink, draw: draw), index)
                }
                lifted(
                    NativeCountryTraveller(scene: scene, ink: ink, travel: still ? 0.6 : travel), scene.movingLayer)
            }
            .animation(still ? Motion.settle(Motion.reduced) : nil) { $0.opacity(raised || !still ? 1 : 0) }
            .clipped()
            .flipsForRightToLeftLayoutDirection(true)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private func lifted(_ layer: some View, _ index: Int) -> some View {
            layer.animation(rise(index)) {
                $0.visualEffect { [up = raised || still] content, geometry in
                    content.offset(y: up ? 0 : geometry.size.height)
                }
            }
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

    enum NativeNeutralScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            context.sun(CGPoint(x: 128, y: 42), radius: 16, ink)
            context.fill(.hill(96...290, peak: CGPoint(x: 186, y: 74)), with: .color(ink.slope))
            context.fill(.hill(20...190, peak: CGPoint(x: 104, y: 50)), with: .color(ink.mid))
            for (center, base, height) in [
                (168.0, 71.0, 9.0), (175.0, 67.0, 12.0), (182.0, 64.0, 9.0), (112.0, 86.0, 9.0),
            ] {
                context.conifer(center, base: base, height: height, ink)
            }
            pen.curve(
                ink.slope,
                [
                    (98, 86), (100, 86), (94, 93), (98, 101), (88, 110), (76, 118), (72, 130), (62, 130), (66, 116),
                    (80, 107), (90, 100), (89, 93),
                ])
        }

        static let field: NativeCountryDrawing = { context, ink in
            context.fill(.hill(70...330, peak: CGPoint(x: 200, y: 40)), with: .color(ink.ridge))
            var rows = context
            rows.clip(to: .hill(70...330, peak: CGPoint(x: 200, y: 40)))
            let green = ink.leaf.mix(with: ink.deep, by: 0.34)
            for index in 0..<6 {
                let left = 104 + Double(index) * 9
                NativeLandmarkPen(context: rows).shape(
                    green, [(left, 132), (left + 4, 132), (150 + Double(index) * 4, 98), (148 + Double(index) * 4, 98)])
            }
        }

        static let trees: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            for (center, height) in [(84.0, 28.0), (98.0, 20.0), (144.0, 46.0), (158.0, 34.0), (213.0, 50.0)] {
                pen.foliage(center, 130, height, ink)
            }
            pen.box(ink.stone, 187, 95.4, 4, 9)
            pen.box(ink.roof, 186.2, 94.4, 5.6, 1.6)
            pen.shaded(.box(168, 112, 30, 18), ink.pale, ink.stone, from: 187)
            pen.shaded(
                .polygon([(164.6, 113), (171, 101.6), (194, 101.6), (201.4, 113)]), ink.roof,
                ink.roof.mix(with: ink.deep, by: 0.26), from: 189)
            for left in [171.0, 189.6] {
                pen.box(ink.deep, left, 116, 5, 5)
                pen.boxes(ink.pale, [[left + 2.1, 116, 0.8, 5], [left, 118.1, 5, 0.8]])
                pen.box(ink.slope, left - 0.8, 121, 6.6, 1.1)
            }
            pen.box(ink.roof, 180, 117, 5.4, 13)
            pen.oval(ink.accent, 183.6, 123, 1.2, 1.2)
            for post in 0..<8 { pen.box(ink.pale, 104 + Double(post) * 5, 122, 1.3, 8) }
            pen.boxes(ink.pale, [[103, 123.6, 38, 1.1], [103, 126.6, 38, 1.1]])
            context.ground(ink)
        }

        static func flock(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeLandmarkPen(context: context)
            for (index, start) in [(28.0, 74.0), (9.0, 64.0), (12.0, 84.0)].enumerated() {
                let bird = pen.moved(
                    start.0 + 62 * travel, start.1 - 42 * sin(travel * .pi / 2), scale: index == 0 ? 1 : 0.8, turn: -10)
                let lift = 5.5 * sin(travel * 34 + Double(index) * 1.7)
                bird.curve(ink.stone, [(1.6, -0.8), (-0.6, -3 - lift * 0.8), (-5, -4 - lift), (-3, -1)])
                bird.shape(ink.mid, [(-4.6, -0.6), (-10, -1.8), (-8.4, 0), (-10, 1.6), (-4.6, 0.8)])
                bird.curve(ink.mid, [(-5.4, 0), (-1, -1.8), (4, -1.7), (6, -0.6), (3, 1.4), (-1, 1.7)])
                bird.curve(ink.slope, [(2.4, -0.8), (-0.4, -3.4 - lift), (-6.4, -4.6 - lift * 1.4), (-2.6, -0.6)])
                bird.shape(ink.accent, [(5.6, -1.2), (8, -0.4), (5.6, 0.2)])
            }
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
