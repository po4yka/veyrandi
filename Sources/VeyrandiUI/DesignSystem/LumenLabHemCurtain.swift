#if os(iOS) && DEBUG
    import SwiftUI

    extension EnvironmentValues {
        @Entry var lumenLabHemBand = LumenHeroBand.limit
    }

    struct LumenLabHemLayer: View, Equatable {
        let scene: LumenLabHemScene
        let part: LumenLabHemPart

        nonisolated static func == (left: LumenLabHemLayer, right: LumenLabHemLayer) -> Bool {
            left.scene == right.scene && left.part == right.part
        }

        var body: some View {
            Canvas { [scene, part] context, size in
                scene.draw(part, in: &context, size: size)
            }
        }
    }

    private struct LumenLabHemPictureKey: Equatable {
        let scene: LumenLabHemScene
        let part: LumenLabHemPart
        let size: CGSize
        let dark: Bool
    }

    private struct LumenLabHemPicture: View {
        let scene: LumenLabHemScene
        let part: LumenLabHemPart
        @State private var drawn: (key: LumenLabHemPictureKey, image: CGImage)?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var scale

        private static let live = ProcessInfo.processInfo.arguments.contains("-lumen-lab-hem-canvas")

        var body: some View {
            GeometryReader { geometry in
                let key = LumenLabHemPictureKey(
                    scene: scene, part: part, size: geometry.size, dark: colorScheme == .dark)
                Group {
                    if let drawn, drawn.key == key {
                        Image(decorative: drawn.image, scale: scale)
                    } else {
                        LumenLabHemLayer(scene: scene, part: part).equatable()
                    }
                }
                .task(id: key) { draw(key) }
            }
        }

        private func draw(_ key: LumenLabHemPictureKey) {
            guard !Self.live, !scene.moving, !scene.paint.plain, key.size.width > 0, key.size.height > 0 else { return }
            let renderer = ImageRenderer(
                content: LumenLabHemLayer(scene: scene, part: part)
                    .frame(width: key.size.width, height: key.size.height)
                    .environment(\.colorScheme, colorScheme))
            renderer.scale = scale
            if let image = renderer.cgImage { drawn = (key, image) }
        }
    }

    private struct LumenLabHemBandShape: View {
        let peak: Double
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabBandWidth) private var width

        private static let reach = 2.5

        private var stops: [Gradient.Stop] {
            (0...16).map { step in
                let offset = (Double(step) / 16 - 0.5) * Self.reach * 2
                return .init(color: .white.opacity(peak * exp(-offset * offset)), location: Double(step) / 16)
            }
        }

        var body: some View {
            GeometryReader { geometry in
                LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
                    .frame(width: geometry.size.width * width * Self.reach * 2)
                    .position(
                        x: geometry.size.width * LumenHeroBand.center(tilt: tilt ?? 0), y: geometry.size.height / 2)
            }
            .allowsHitTesting(false)
        }
    }

    private struct LumenLabHemSheet: View {
        let scene: LumenLabHemScene
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabHemBand) private var limit
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let sheet = LumenLabHemPicture(scene: scene, part: .sheet)
            if tilt == nil || reduceMotion || scene.paint.plain || scene.plan.hidden {
                sheet
            } else if scene.paint.dark {
                sheet.overlay { sheet.opacity(limit).mask { LumenLabHemBandShape(peak: 1) }.blendMode(.plusLighter) }
            } else {
                sheet.overlay { Lumen.page.mask { sheet.mask { LumenLabHemBandShape(peak: limit) } } }
            }
        }
    }

    private struct LumenLabHemWindow: View {
        let scene: LumenLabHemScene
        let front: Double

        private static let light = Gradient(stops: [
            .init(color: .clear, location: 0), .init(color: .white, location: 0.7), .init(color: .clear, location: 1),
        ])

        var body: some View {
            GeometryReader { geometry in
                let layout = scene.layout(geometry.size)
                let from = layout.complete.first.map { layout.place($0.index) } ?? 0
                let span = (layout.complete.last.map { layout.place($0.index) } ?? 0) - from
                let size = span * LumenLabHemLight.window
                LinearGradient(gradient: Self.light, startPoint: .leading, endPoint: .trailing)
                    .frame(width: max(size, 1))
                    .position(x: from + span * front - size / 2, y: geometry.size.height / 2)
            }
        }
    }

    private struct LumenLabHemRun: View {
        let scene: LumenLabHemScene
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private static let fixed = LumenLabLaunch.value("-lumen-lab-hem-light").flatMap(Double.init)

        var body: some View {
            let speed = scene.speed
            if speed > 0, !scene.plan.hidden, !reduceMotion {
                if let fixed = Self.fixed {
                    light(turn: fixed)
                } else {
                    LumenLabClock { time in
                        if let turn = time.flatMap({ LumenLabHemLight.turn(time: $0, speed: speed) }) {
                            light(turn: turn)
                        }
                    }
                }
            }
        }

        private func light(turn: Double) -> some View {
            LumenLabHemPicture(scene: scene, part: .hot)
                .mask { LumenLabHemWindow(scene: scene, front: LumenLabHemLight.front(turn: turn)) }
                .allowsHitTesting(false)
        }
    }

    struct LumenLabHemCurtain: View {
        let plan: LumenLabHemPlan
        var first = 0
        @State private var previous: Int?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private static let fixed = LumenLabLaunch.value("-lumen-lab-hem-morph").flatMap(Double.init)

        var body: some View {
            if let fixed = Self.fixed {
                LumenLabHemStage(plan: plan, first: first, from: 0, part: fixed)
            } else {
                KeyframeAnimator(initialValue: 1.0, trigger: first) { part in
                    LumenLabHemStage(plan: plan, first: first, from: previous, part: reduceMotion ? 1 : part)
                } keyframes: { _ in
                    KeyframeTrack {
                        MoveKeyframe(0)
                        SpringKeyframe(
                            1, duration: Motion.seconds(LumenHeroMotion.fill),
                            spring: Motion.calmSpring(LumenHeroMotion.fill))
                    }
                }
                .onChange(of: first) { old, _ in previous = old }
            }
        }
    }

    private struct LumenLabHemStage: View {
        let plan: LumenLabHemPlan
        let first: Int
        let from: Int?
        let part: Double
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.displayScale) private var scale
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4
        @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 164

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let tint = Lumen.tint(palette)
            let arc =
                (plan.complete.last?.net ?? 0) < 0
                ? LumenMood.deficit.arc(tint: tint) : LumenMood.surplus.arc(tint: tint)
            let edge = Color.white.mix(with: arc[1], by: 0.25)
            let paint = LumenLabHemPaint(
                ink: colors.ink, neutral: colorScheme == .dark ? edge : colors.neutral, tint: tint,
                rise: LumenMood.surplus.arc(tint: tint),
                fall: LumenMood.deficit.arc(tint: tint), dark: colorScheme == .dark, plain: contrast == .increased,
                line: line, scale: scale)
            let scene = LumenLabHemScene(plan: plan, paint: paint, first: first, from: from, part: part)
            let rest = LumenLabHemScene(plan: plan.resting, paint: paint, first: first, from: from, part: part)
            let dim = contrast == .increased ? 0.6 : NativeChartStyle.dimOpacity + 0.1
            ZStack {
                LumenLabHemSheet(scene: rest).opacity(plan.selection == nil ? 1 : dim)
                if !scene.moving { LumenLabHemRun(scene: rest).opacity(plan.selection == nil ? 1 : 0) }
                LumenLabHemPicture(scene: scene, part: .line)
                marker(scene)
            }
            .frame(height: min(max(height, 120), 280))
            .clipped()
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.fast), value: plan.selection == nil)
            .accessibilityHidden(true)
        }

        private func marker(_ scene: LumenLabHemScene) -> some View {
            GeometryReader { geometry in
                let layout = scene.layout(geometry.size)
                if !plan.hidden, let index = plan.selection, layout.snapshots.indices.contains(index),
                    let snapshot = layout.snapshots[index]
                {
                    NativeChartValueMarker()
                        .position(x: layout.place(index), y: layout.level(snapshot.net))
                        .transition(
                            reduceMotion ? .opacity : .scale(scale: Motion.menuFrom).combined(with: .opacity))
                }
            }
            .allowsHitTesting(false)
        }
    }
#endif
