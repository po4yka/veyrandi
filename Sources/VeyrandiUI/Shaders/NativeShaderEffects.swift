#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The Metal library of the VeyrandiUI package bundle. `Bundle.module` stops the process when the bundle is
    /// missing, so the library loads from the bundle that `VeyrandiTypography` finds.
    @MainActor
    enum NativeShaderLibrary {
        static var library: ShaderLibrary { .bundle(VeyrandiTypography.localizationBundle) }
    }

    /// The frost reveal: a layer effect with a progress argument. It is disabled at progress 0, so the view
    /// keeps its identity and layout.
    private struct FrostRevealModifier: ViewModifier {
        let progress: Double
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.layerEffect(
                NativeShaderLibrary.library.veyrandiFrost(.float(progress)),
                maxSampleOffset: CGSize(width: 6, height: 6), isEnabled: progress > 0 && !reduceMotion)
        }
    }

    /// The frost reveal over a page. A layer effect cannot sample UIKit views (lists, forms, bars) and draws a
    /// placeholder instead, so the page uses the system blur under the grain mask of the frost.
    private struct PageFrostModifier: ViewModifier {
        let progress: Double
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            let plays = progress > 0 && !reduceMotion
            content
                .blur(radius: plays ? NativeShaderPlan.pageFrostRadius * progress : 0)
                .overlay {
                    Color.black
                        .ignoresSafeArea()
                        .colorEffect(NativeShaderLibrary.library.veyrandiGrain(.float(progress)), isEnabled: plays)
                        .opacity(plays ? 1 : 0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        }
    }

    /// The ink bleed: a color effect with a progress argument. It is disabled at progress 1.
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

    /// The scrub lens of a column chart (Over time): a distortion effect centered on the touch, with a hairline
    /// rim. It exists only while a finger is down. A line chart shows the glass marker of the selected value
    /// instead (`NativeChartValueMarker`): a column has no line for the marker to sit on.
    /// The scrub lens appears and leaves over the fast duration (DESIGN.md section 10); it keeps its last point
    /// while it leaves. Reduce Motion shows no lens.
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

    /// One frame of the lens: the magnification and the rim grow with `strength`.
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

    /// The scan sweep: one hard-edged band in the label color over the view while a document run is active.
    private struct ScanSweepModifier: ViewModifier {
        let active: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.overlay {
                if active {
                    TimelineView(.animation(paused: reduceMotion)) { timeline in
                        let phase: Double = NativeShaderPlan.sweepPhase(
                            elapsed: timeline.date.timeIntervalSinceReferenceDate, reduceMotion: reduceMotion)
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
            }
        }
    }

    /// Runs a timed effect. It owns the start of the run, ends it after `duration`, and passes the share of the
    /// run that has passed to `effect`. A new trigger starts a run; a trigger that plays nothing stops it.
    /// The effect closure takes and returns `AnyView`: a closure over `Content` would make the modifier type
    /// depend on itself.
    private struct TimedRunModifier<Trigger: Equatable>: ViewModifier {
        let trigger: Trigger
        let duration: Double
        let plays: (Trigger, Trigger) -> Bool
        let effect: (AnyView, Double) -> AnyView
        @State private var start: Date?

        func body(content: Content) -> some View {
            TimelineView(.animation(paused: start == nil)) { timeline in
                effect(
                    AnyView(content),
                    NativeShaderPlan.fraction(
                        elapsed: start.map { timeline.date.timeIntervalSince($0) }, duration: duration))
            }
            .onChange(of: trigger) { old, new in start = plays(old, new) ? Date() : nil }
            .task(id: start) {
                guard start != nil else { return }
                try? await Task.sleep(for: .seconds(duration))
                if !Task.isCancelled { start = nil }
            }
        }
    }

    extension View {
        /// Returns the view through the frost: a 6 pt blur under a grain that clears as `progress` falls to 0.
        /// The effect is off at 0 and with Reduce Motion, and it does not change the layout.
        func frostReveal(progress: Double) -> some View {
            modifier(FrostRevealModifier(progress: progress))
        }

        /// Grows the colored part from its left edge as `progress` rises to 1, with an irregular leading edge.
        /// `size` is the size of the view. The effect is off at 1 and with Reduce Motion.
        func inkBleed(progress: Double, size: CGSize) -> some View {
            modifier(InkBleedModifier(progress: progress, size: size))
        }

        /// Magnifies the content under a 36 pt lens at `center` (nil: no lens) and draws a hairline rim.
        func scrubLens(at center: CGPoint?) -> some View {
            modifier(ScrubLensModifier(center: center))
        }

        /// Draws one sweeping band in the label color while `active`. Reduce Motion draws it still at 40 %.
        func scanSweep(active: Bool) -> some View {
            modifier(ScanSweepModifier(active: active))
        }

        /// Plays the frost reveal for about 0.2 s when amounts change from hidden to shown. Hiding is immediate
        /// and stops a running reveal.
        func frostOnShow(hidden: Bool) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: hidden, duration: NativeShaderPlan.frostDuration,
                    plays: { NativeShaderPlan.playsFrost(wasHidden: $0, isHidden: $1) },
                    effect: { AnyView($0.frostReveal(progress: 1 - $1)) }))
        }

        /// Plays the frost reveal for about 0.2 s when the app lock lifts.
        func frostOnUnlock(locked: Bool) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: locked, duration: NativeShaderPlan.frostDuration,
                    plays: { NativeShaderPlan.playsUnlockFrost(wasLocked: $0, isLocked: $1) },
                    effect: { AnyView($0.modifier(PageFrostModifier(progress: 1 - $1))) }))
        }

        /// Plays the ink bleed once when a person's save or a Cover flips the status from within to over. A first
        /// view, a sync, an import, or a rate change shows the static bar (DESIGN.md section 10).
        func inkBleedOnFlip(status: NativeBudgetBarShares.Status, size: CGSize, afterSave: Bool) -> some View {
            modifier(
                TimedRunModifier(
                    trigger: status, duration: NativeShaderPlan.inkDuration,
                    plays: { afterSave && NativeShaderPlan.playsInkBleed(from: $0, to: $1) },
                    effect: { AnyView($0.inkBleed(progress: $1, size: size)) }))
        }
    }
#else
    import SwiftUI

    extension View {
        /// The frost reveal plays on iOS only; other platforms show the final state.
        func frostOnShow(hidden: Bool) -> some View { self }
    }
#endif
