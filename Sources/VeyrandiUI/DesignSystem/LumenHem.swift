#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    private struct LumenHemLayer: View, Equatable {
        let scene: LumenHemScene
        let part: LumenHemPart

        nonisolated static func == (left: LumenHemLayer, right: LumenHemLayer) -> Bool {
            left.scene == right.scene && left.part == right.part
        }

        var body: some View {
            Canvas { [scene, part] context, size in
                scene.draw(part, in: &context, size: size)
            }
        }
    }

    private struct LumenHemWindow: View {
        let scene: LumenHemScene
        let front: Double

        private static let light = Gradient(stops: [
            .init(color: .clear, location: 0), .init(color: .white, location: 0.7), .init(color: .clear, location: 1),
        ])

        var body: some View {
            GeometryReader { geometry in
                let layout = scene.layout(geometry.size)
                let shown = layout.complete.filter { $0.index >= scene.first }
                let from = shown.first.map { layout.place($0.index) } ?? 0
                let span = (shown.last.map { layout.place($0.index) } ?? 0) - from
                let size = span * LumenHemLight.window
                LinearGradient(gradient: Self.light, startPoint: .leading, endPoint: .trailing)
                    .frame(width: max(size, 1))
                    .position(x: from + span * front - size / 2, y: geometry.size.height / 2)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
    }

    private struct LumenHemRun: View {
        let scene: LumenHemScene

        var body: some View {
            let speed = scene.speed
            LumenHeroClock(speed: speed, enabled: speed > 0 && !scene.hidden) { time in
                if let time {
                    LumenHemLayer(scene: scene, part: .hot).equatable()
                        .mask {
                            LumenHemWindow(
                                scene: scene, front: LumenHemLight.front(turn: LumenHemLight.turn(time: time)))
                        }
                }
            }
            .allowsHitTesting(false)
        }
    }

    struct LumenHem: View {
        let snapshots: [LumenHemSnapshot?]
        let first: Int
        @Binding var selection: Int?
        let hidden: Bool
        let loops: Bool
        @State private var range: (first: Int, from: Int?)
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        init(
            snapshots: [LumenHemSnapshot?], first: Int = 0, selection: Binding<Int?>, hidden: Bool = false,
            loops: Bool = true
        ) {
            self.snapshots = snapshots
            self.first = first
            _selection = selection
            self.hidden = hidden
            self.loops = loops
            _range = State(initialValue: (first, nil))
        }

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: range.first) { part in
                LumenHemStage(
                    snapshots: snapshots, first: range.first, from: range.from, part: reduceMotion ? 1 : part,
                    selection: $selection, hidden: hidden, loops: loops)
            } keyframes: { _ in
                KeyframeTrack {
                    MoveKeyframe(0)
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .onChange(of: first) { old, new in range = (new, old) }
        }
    }

    private struct LumenHemStage: View {
        let snapshots: [LumenHemSnapshot?]
        let first: Int
        let from: Int?
        let part: Double
        @Binding var selection: Int?
        let hidden: Bool
        let loops: Bool
        @GestureState private var hold: CGPoint?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.displayScale) private var scale
        @Environment(\.lumenOpticsLight) private var light
        @Environment(\.lumenOpticsResponses) private var responses
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line
        @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 164

        private var shown: Int? { hidden ? nil : selection }

        private var paint: LumenHemPaint {
            let thread = LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: line)
            let mood = LumenHemLight.mood(net: snapshots.last { $0 != nil }??.net)
            return LumenHemPaint(
                thread: thread,
                neutral: colorScheme == .dark
                    ? thread.bright(thread.arc(mood.lumen)) : OverviewColors(palette: palette).neutral,
                scale: scale)
        }

        var body: some View {
            let scene = LumenHemScene(
                snapshots: snapshots, paint: paint, first: first, selection: shown, hidden: hidden, from: from,
                part: part)
            let dim = contrast == .increased ? 0.6 : NativeChartStyle.dimOpacity + 0.1
            ZStack {
                sheet(scene.resting).opacity(shown == nil ? 1 : dim)
                if loops, !scene.moving { LumenHemRun(scene: scene.resting).opacity(shown == nil ? 1 : 0) }
                LumenHemLayer(scene: scene, part: .line).equatable()
                marker(scene)
            }
            .frame(height: min(max(height, 120), 280))
            .clipped()
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.fast), value: shown == nil)
            .overlay { GeometryReader { geometry in touch(scene, geometry) } }
            .nativeScrubHaptic(hold == nil ? nil : shown)
            .onChange(of: hold) { old, new in
                guard old == nil, let new, let light, !light.stopped else { return }
                responses?.touched(at: SIMD2(new.x + light.place.inset.x, new.y + light.place.inset.y))
            }
        }

        @ViewBuilder private func sheet(_ scene: LumenHemScene) -> some View {
            let layer = LumenHemLayer(scene: scene, part: .sheet).equatable()
            if hidden {
                layer
            } else {
                layer.lumenHeroBand()
            }
        }

        private func marker(_ scene: LumenHemScene) -> some View {
            GeometryReader { geometry in
                let layout = scene.layout(geometry.size)
                if let index = shown, layout.snapshots.indices.contains(index), let snapshot = layout.snapshots[index] {
                    NativeChartValueMarker()
                        .position(x: layout.place(index), y: layout.level(snapshot.net))
                        .transition(reduceMotion ? .opacity : .scale(scale: Motion.menuFrom).combined(with: .opacity))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .allowsHitTesting(false)
        }

        private func touch(_ scene: LumenHemScene, _ geometry: GeometryProxy) -> some View {
            let layout = scene.layout(geometry.size)
            let origin = geometry.frame(in: .global).origin
            let index: (CGPoint) -> Int? = { point in
                layout.nearest(to: direction == .rightToLeft ? geometry.size.width - point.x : point.x)
            }
            return Color.clear.contentShape(.rect)
                .gesture(
                    SpatialTapGesture().onEnded { tap in
                        guard !hidden, let near = index(tap.location) else { return }
                        selection = near == selection ? nil : near
                    }
                    .exclusively(
                        before: LongPressGesture(minimumDuration: 0.25)
                            .sequenced(before: DragGesture(minimumDistance: 0))
                            .updating($hold) { value, state, _ in
                                if !hidden, case .second(true, let drag?) = value {
                                    let start = drag.startLocation
                                    state = state ?? CGPoint(x: origin.x + start.x, y: origin.y + start.y)
                                }
                            }
                            .onChanged { value in
                                guard !hidden, case .second(true, let drag?) = value, let near = index(drag.location)
                                else { return }
                                selection = near
                            }
                    ))
        }
    }
#endif
