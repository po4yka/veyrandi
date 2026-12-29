#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenClothMark: View {
        let cloth: LumenCloth?
        let colors: [Color]
        var focus: Int?
        var day: Int?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction

        private var paint: LumenThreadPaint {
            LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: LumenThreadPaint.line)
        }

        var body: some View {
            layers.environment(\.layoutDirection, .leftToRight)
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }

        @ViewBuilder private var layers: some View {
            let paint = paint
            let neutral = OverviewColors(palette: palette).neutral
            if let cloth {
                let pose = cloth.pose(focus: focus)
                let end = day.map(cloth.end(of:))
                LumenClothCanvas(
                    pose: pose, count: cloth.count, hasEarlier: cloth.hasEarlier, colors: colors, neutral: neutral,
                    paint: paint
                )
                .animation(reduceMotion ? nil : Motion.settle(Motion.long), value: pose)
                .mask { LumenClothCut(end: end, dim: paint.dim) }
                .overlay {
                    ZStack {
                        if let end {
                            LumenClothCursor(pose: pose, end: end, hasEarlier: cloth.hasEarlier, neutral: neutral)
                                .transition(.opacity)
                        }
                    }
                    .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.fast), value: end == nil)
                }
            } else {
                LumenClothRest(color: paint.ink.opacity(NativeChartStyle.trackOpacity(colorScheme)), paint: paint)
            }
        }
    }

    private struct LumenClothRest: View {
        let color: Color
        let paint: LumenThreadPaint

        var body: some View {
            Canvas { context, size in
                let threads = Path { path in
                    for thread in 0..<LumenCloth.slots {
                        let level = size.height * (Double(thread) + 0.5) / Double(LumenCloth.slots)
                        path.move(to: CGPoint(x: 0, y: level))
                        path.addLine(to: CGPoint(x: size.width, y: level))
                    }
                }
                context.stroke(threads, with: .color(color), style: paint.style())
            }
        }
    }

    private struct LumenClothCut: View {
        let end: Double?
        let dim: Double

        var body: some View {
            let bleed = LumenClothPlane.bleed
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    Color.black.frame(width: bleed + (proxy.size.width - 2 * bleed) * (end ?? 1))
                    Color.black.opacity(end == nil ? 1 : dim)
                }
            }
            .padding(-bleed)
        }
    }

    private struct LumenClothCursor: View {
        let pose: LumenClothPose
        let end: Double
        let hasEarlier: Bool
        let neutral: Color

        var body: some View {
            GeometryReader { proxy in
                let step = pose.step(at: end)
                let place = end * proxy.size.width
                let lead = proxy.size.height * (1 - pose.lead(step))
                let earlier = proxy.size.height * (1 - pose.earlier(step))
                Path { path in
                    path.move(to: CGPoint(x: place, y: hasEarlier ? min(lead, earlier) : lead))
                    path.addLine(to: CGPoint(x: place, y: proxy.size.height))
                }
                .stroke(
                    neutral,
                    style: StrokeStyle(
                        lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round,
                        dash: NativeChartValueMarker.guideDash))
                if hasEarlier {
                    Circle().fill(neutral)
                        .frame(width: NativeChartStyle.markDiameter, height: NativeChartStyle.markDiameter)
                        .position(x: place, y: earlier)
                }
                NativeChartValueMarker().position(x: place, y: lead)
            }
        }
    }

    private struct LumenClothPlane: View {
        static let bleed = NativeChartStyle.endDotDiameter
        let draw: (inout GraphicsContext, CGSize) -> Void

        var body: some View {
            Canvas { context, size in
                context.translateBy(x: Self.bleed, y: Self.bleed)
                draw(&context, CGSize(width: size.width - 2 * Self.bleed, height: size.height - 2 * Self.bleed))
            }
            .padding(-Self.bleed)
        }
    }

    private struct LumenClothCanvas: View, Animatable {
        private static let quiet = 0.35
        private static let lit = 0.6
        private static let plain = 0.6
        var pose: LumenClothPose
        let count: Int
        let hasEarlier: Bool
        let colors: [Color]
        let neutral: Color
        let paint: LumenThreadPaint

        var animatableData: LumenSpectrumVector {
            get { pose.vector }
            set { pose.vector = newValue }
        }

        var body: some View {
            LumenClothPlane { context, size in
                let scene = LumenClothScene(pose: pose, size: size)
                if hasEarlier {
                    let track = NativeChartStyle.trackOpacity(paint.dark ? .dark : .light)
                    context.fill(scene.less, with: .color(paint.ink.opacity(track)))
                }
                for band in 0..<min(count, colors.count) {
                    var layer = context
                    layer.clip(to: scene.plot)
                    layer.opacity = pose.light(band)
                    let glow = pose.glow(band)
                    let strength = paint.plain ? Self.plain : Self.quiet + (Self.lit - Self.quiet) * glow
                    let thread = paint.ink.mix(with: colors[band], by: glow).opacity(strength)
                    layer.fill(scene.area(band), with: .color(thread.opacity(paint.plain ? 0.24 : 0.14)))
                    layer.stroke(scene.threads(band), with: .color(thread), style: paint.style())
                    layer.fill(scene.cap(band), with: .color(colors[band]))
                }
                if hasEarlier {
                    let earlier = scene.line(pose.earlier)
                    var gap = context
                    gap.blendMode = .destinationOut
                    gap.stroke(
                        earlier, with: .color(.black),
                        style: line(NativeChartStyle.earlierLineWidth + 2 * LumenCloth.gap))
                    context.stroke(earlier, with: .color(neutral), style: line(NativeChartStyle.earlierLineWidth))
                }
                context.stroke(
                    scene.line(pose.lead), with: .color(paint.tint),
                    style: line(NativeChartStyle.currentLineWidth))
                context.fill(scene.dot, with: .color(paint.tint))
            }
        }

        private func line(_ width: CGFloat) -> StrokeStyle {
            StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        }
    }

    private struct LumenClothScene {
        static let cap = 4.0
        let pose: LumenClothPose
        let size: CGSize
        private let steps = LumenCloth.steps

        init(pose: LumenClothPose, size: CGSize) {
            self.pose = pose; self.size = size
        }

        private func point(_ step: Int, _ value: Double) -> CGPoint {
            CGPoint(x: Double(step) / Double(steps.upperBound) * size.width, y: size.height * (1 - value))
        }

        var dot: Path {
            let spot = point(steps.upperBound, pose.lead(steps.upperBound))
            let side = NativeChartStyle.endDotDiameter
            return Path(ellipseIn: CGRect(x: spot.x - side / 2, y: spot.y - side / 2, width: side, height: side))
        }

        func line(_ value: (Int) -> Double) -> Path {
            Path { $0.addLines(steps.map { point($0, value($0)) }) }
        }

        var plot: Path {
            Path(CGRect(x: -Self.cap, y: 0, width: size.width + 2 * Self.cap, height: size.height))
        }

        var less: Path { area { (pose.lead($0), max(pose.lead($0), pose.earlier($0))) } }

        func area(_ band: Int) -> Path {
            area { step in
                let base = pose.base(band, step)
                let height = pose.height(band, step)
                let inset = min(LumenCloth.gap / size.height, height) / 2
                return (base + inset, base + height - inset)
            }
        }

        private func area(_ edges: (Int) -> (low: Double, high: Double)) -> Path {
            let edges = steps.map { step in
                let edge = edges(step)
                return (low: point(step, edge.low), high: point(step, edge.high))
            }
            return Path { path in
                path.addLines(edges.map(\.low) + edges.reversed().map(\.high))
                path.closeSubpath()
            }
        }

        func threads(_ band: Int) -> Path {
            let bases = steps.map { pose.base(band, $0) }
            return Path { path in
                for level in pose.levels(band, height: size.height) {
                    var drawing = false
                    for step in steps {
                        guard pose.height(band, step) >= level else {
                            drawing = false
                            continue
                        }
                        let next = point(step, bases[step] + level)
                        if drawing { path.addLine(to: next) } else { path.move(to: next) }
                        drawing = true
                    }
                }
            }
        }

        func cap(_ band: Int) -> Path {
            let last = steps.upperBound
            let height = pose.height(band, last) * size.height
            guard height > 0 else { return Path() }
            let shown = max(LumenCloth.gap, height - LumenCloth.gap)
            let middle = point(last, pose.base(band, last)).y - height / 2
            return Path(
                roundedRect: CGRect(
                    x: size.width - Self.cap / 2, y: middle - shown / 2, width: Self.cap, height: shown),
                cornerRadius: min(Self.cap, shown) / 2)
        }
    }
#endif
