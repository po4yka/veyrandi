#if os(iOS)
    import Combine
    import SwiftUI
    import VeyrandiApplication

    @MainActor
    enum NativeShaderLibrary {
        static var library: ShaderLibrary { .bundle(VeyrandiTypography.localizationBundle) }
    }

    private struct FrostRevealModifier: ViewModifier {
        let progress: Double
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.layerEffect(
                NativeShaderLibrary.library.veyrandiFrost(.float(progress)),
                maxSampleOffset: CGSize(width: 6, height: 6), isEnabled: progress > 0 && !reduceMotion)
        }
    }

    private struct PageFrostModifier: ViewModifier {
        let progress: Double
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            let plays = progress > 0 && !reduceMotion
            content
                .blur(radius: plays ? NativeShaderPlan.pageFrostRadius * progress : 0)
                .overlay {
                    Rectangle()
                        .fill(
                            ImagePaint(
                                image: Image("PageFrostGrain", bundle: VeyrandiTypography.localizationBundle)
                                    .interpolation(.none),
                                scale: 2 / 3)
                        )
                        .ignoresSafeArea()
                        .opacity(plays ? progress : 0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        }
    }

    private struct InkBleedModifier: ViewModifier {
        let progress: Double
        let size: CGSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.colorEffect(
                NativeShaderLibrary.library.veyrandiInk(.float(progress), .float2(size)),
                isEnabled: progress < 1 && !reduceMotion)
        }
    }

    private struct ScrubLensModifier: ViewModifier {
        let center: CGPoint?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var strength = 0.0
        @State private var point = CGPoint.zero

        func body(content: Content) -> some View {
            let active = center != nil && !reduceMotion
            content
                .modifier(ScrubLensLayer(point: point, strength: strength))
                .onChange(of: center) { _, value in if let value { point = value } }
                .onChange(of: active, initial: true) { _, isActive in
                    if let center { point = center }
                    withAnimation(Motion.settle(Motion.fast)) { strength = isActive ? 1 : 0 }
                }
        }
    }

    private struct ScrubLensLayer: ViewModifier, Animatable {
        let point: CGPoint
        var strength: Double
        var animatableData: Double {
            get { strength }
            set { strength = newValue }
        }

        func body(content: Content) -> some View {
            let offset = CGFloat(NativeShaderPlan.lensSampleOffset())
            let diameter = CGFloat(NativeShaderPlan.lensRadius * 2)
            let scale = 1 + (NativeShaderPlan.lensScale - 1) * strength
            content
                .distortionEffect(
                    NativeShaderLibrary.library.veyrandiLens(
                        .float2(point), .float(NativeShaderPlan.lensRadius), .float(scale)),
                    maxSampleOffset: CGSize(width: offset, height: offset), isEnabled: strength > 0
                )
                .overlay {
                    if strength > 0 {
                        Circle().strokeBorder(Color.primary.opacity(0.3 * strength), lineWidth: 0.5)
                            .frame(width: diameter, height: diameter)
                            .position(point)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
        }
    }

    @MainActor
    private struct ShaderPlayback: DynamicProperty {
        @Environment(\.accessibilityReduceMotion) var reduceMotion
        @Environment(\.scenePhase) private var phase
        @Environment(\.applicationLockSession) private var lock
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

        var foreground: Bool { phase == .active && lock?.shouldCover != true && !lowPower }
        var canAnimate: Bool { foreground && !reduceMotion }

        func observe(_ view: some View) -> some View {
            view.onReceive(
                NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
                    .receive(on: DispatchQueue.main)
            ) { _ in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
        }
    }

    private struct ScanSweepModifier: ViewModifier {
        let active: Bool
        private var playback = ShaderPlayback()

        func body(content: Content) -> some View {
            playback.observe(
                content.overlay {
                    if active, playback.foreground {
                        TimelineView(.animation(paused: playback.reduceMotion)) { timeline in
                            let phase: Double = NativeShaderPlan.sweepPhase(
                                elapsed: timeline.date.timeIntervalSinceReferenceDate,
                                reduceMotion: playback.reduceMotion)
                            GeometryReader { geometry in
                                Color.black.colorEffect(
                                    NativeShaderLibrary.library.veyrandiSweep(
                                        .float(phase), .float2(geometry.size), .color(.primary),
                                        .float(NativeShaderPlan.sweepOpacity)))
                            }
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                })
        }
    }

    private struct TimedRunModifier<Trigger: Equatable>: ViewModifier {
        let trigger: Trigger
        let duration: Double
        var held = false
        let plays: (Trigger, Trigger) -> Bool
        let effect: (AnyView, Double) -> AnyView
        @State private var start: Date?
        @State private var waits = false
        private var playback = ShaderPlayback()

        func body(content: Content) -> some View {
            playback.observe(
                TimelineView(.animation(paused: start == nil || !playback.canAnimate)) { timeline in
                    effect(
                        AnyView(content),
                        waits && playback.canAnimate
                            ? 0
                            : NativeShaderPlan.fraction(
                                elapsed: playback.canAnimate ? start.map { timeline.date.timeIntervalSince($0) } : nil,
                                duration: duration))
                }
            )
            .onChange(of: trigger) { old, new in
                let run = NativeShaderPlan.run(plays: playback.canAnimate && plays(old, new), held: held)
                waits = run == .held
                start = run == .now ? Date() : nil
            }
            .onChange(of: held) { _, held in
                guard waits, !held, playback.canAnimate else { return }
                waits = false
                start = Date()
            }
            .onChange(of: playback.canAnimate) { _, canAnimate in
                if !canAnimate { start = nil; waits = false }
            }
            .task(id: start) {
                guard start != nil else { return }
                try? await Task.sleep(for: .seconds(duration))
                if !Task.isCancelled { start = nil }
            }
        }
    }

    extension View {
        func frostReveal(progress: Double) -> some View {
            modifier(FrostRevealModifier(progress: progress))
        }

        func inkBleed(progress: Double, size: CGSize) -> some View {
            modifier(InkBleedModifier(progress: progress, size: size))
        }

        func scrubLens(at center: CGPoint?) -> some View {
            modifier(ScrubLensModifier(center: center))
        }

        func scanSweep(active: Bool) -> some View {
            modifier(ScanSweepModifier(active: active))
        }

        func frostOnShow(hidden: Bool) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: hidden, duration: NativeShaderPlan.frostDuration,
                    plays: { NativeShaderPlan.playsFrost(wasHidden: $0, isHidden: $1) },
                    effect: { AnyView($0.frostReveal(progress: 1 - $1)) }))
        }

        func frostOnUnlock(locked: Bool) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: locked, duration: NativeShaderPlan.frostDuration,
                    plays: { NativeShaderPlan.playsUnlockFrost(wasLocked: $0, isLocked: $1) },
                    effect: { AnyView($0.modifier(PageFrostModifier(progress: 1 - $1))) }))
        }

        func inkBleedOnFlip(
            status: NativeBudgetBarShares.Status, size: CGSize, afterSave: Bool, held: Bool = false
        ) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: status, duration: NativeShaderPlan.inkDuration, held: held,
                    plays: { afterSave && NativeShaderPlan.playsInkBleed(from: $0, to: $1) },
                    effect: { AnyView($0.inkBleed(progress: $1, size: size)) }))
        }
    }
#else
    import SwiftUI

    extension View {
        func frostOnShow(hidden: Bool) -> some View { self }
    }
#endif
