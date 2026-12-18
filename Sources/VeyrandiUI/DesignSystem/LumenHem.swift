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
        var first = 0
        var recent = 0
        @Binding var selection: Int?
        var hidden = false
        var loops = true
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            LumenHemStage(
                snapshots: snapshots, first: first, recent: recent, fraction: first == 0 ? 0 : 1,
                selection: $selection, hidden: hidden, loops: loops
            )
            .animation(reduceMotion || hidden ? nil : Motion.settle(LumenHeroMotion.fill), value: first == 0)
        }
    }

    #if DEBUG && targetEnvironment(simulator)
        struct LumenHemSample: Equatable, Sendable, PreferenceKey {
            let fraction: Double
            let position: Double
            let level: Double
            let all: Bool

            var coordinates: String { "\(fraction),\(position),\(level)" }

            static let defaultValue: Self? = nil

            static func reduce(value: inout Self?, nextValue: () -> Self?) {
                value = value ?? nextValue()
            }
        }
    #endif

    private struct LumenHemStage: View, Animatable {
        let snapshots: [LumenHemSnapshot?]
        let first: Int
        let recent: Int
        var fraction: Double

        var animatableData: Double {
            get { fraction }
            set { fraction = newValue }
        }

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
                    ? thread.bright(thread.arc(mood)) : OverviewColors(palette: palette).neutral,
                scale: scale)
        }

        var body: some View {
            let scene = LumenHemScene(
                snapshots: snapshots, paint: paint, first: first, selection: shown, hidden: hidden,
                from: first == 0 ? recent : 0,
                part: reduceMotion || hidden ? 1 : (first == 0 ? 1 - fraction : fraction))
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
                #if DEBUG && targetEnvironment(simulator)
                    if LumenLaunchArgument.traceMotion, !hidden, layout.snapshots.indices.contains(recent),
                        let snapshot = layout.snapshots[recent]
                    {
                        let frame = LumenHemSample(
                            fraction: fraction, position: layout.place(recent), level: layout.level(snapshot.net),
                            all: first == 0)
                        Color.clear.preference(key: LumenHemSample.self, value: frame)
                    }
                #endif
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
