public import SwiftUI

/// Decorative processing artwork. Always provide a separate readable status.
/// Owners must deactivate work covered by another presentation or workflow.
public struct ThinkingOrb: View {
    private let state: ThinkingOrbState
    private let size: ThinkingOrbSize
    private let isActive: Bool
    private let voice: OrbVoiceLevel?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mounted = false
    @State private var visible = true
    @State private var playback = OrbPlayback()
    @State private var origin = ContinuousClock.now

    /// `voice` moves the listening state with the words that arrive; Reduce Motion keeps one rest frame.
    public init(
        state: ThinkingOrbState, size: ThinkingOrbSize = .regular, isActive: Bool = true, voice: OrbVoiceLevel? = nil
    ) {
        self.state = state
        self.size = size
        self.isActive = isActive
        self.voice = voice
    }

    private var activity: OrbActivity {
        OrbActivity(
            requested: isActive, mounted: mounted, visible: visible,
            sceneActive: scenePhase == .active, reducedMotion: reduceMotion)
    }

    private var seconds: Double {
        let duration = origin.duration(to: .now).components
        return Double(duration.seconds) + Double(duration.attoseconds) / 1e18
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !activity.shouldAnimate)) { context in
            let time = reduceMotion ? OrbGeometry.representativeTime : playback.elapsed(for: state, at: seconds)
            let level = reduceMotion ? 0 : voice?.level(at: context.date) ?? 0
            OrbDrawing(frame: OrbGeometry.frame(state: state, size: size, time: time, level: level), size: size)
        }
        .frame(width: size.points, height: size.points)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear {
            mounted = true
            synchronize()
        }
        .onDisappear {
            mounted = false
            synchronize()
        }
        .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        .onChange(of: activity) { synchronize() }
        .onChange(of: state) { synchronize() }
    }

    private func synchronize() {
        playback.update(state: state, running: activity.shouldAnimate, now: seconds)
    }
}

/// The AI mark: one static frame of the working orb at 20 pt, in the ink of its surface. It is decorative next to a
/// visible name.
public struct ThinkingOrbMark: View {
    public init() {}

    public var body: some View {
        OrbDrawing(
            frame: OrbGeometry.frame(state: .working, size: .inline, time: OrbGeometry.representativeTime),
            size: .inline
        )
        .frame(width: ThinkingOrbSize.inline.points, height: ThinkingOrbSize.inline.points)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct OrbDrawing: View {
    let frame: OrbFrame
    let size: ThinkingOrbSize
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Canvas { context, bounds in
            let scale = min(bounds.width, bounds.height) * 0.38
            let increased = contrast == .increased
            func shading(_ batch: OrbBatch) -> GraphicsContext.Shading {
                .color(
                    .primary.opacity(
                        OrbContrast.opacity(batch.opacity, increased: increased, visibility: batch.visibility)))
            }
            func position(_ point: OrbPoint) -> CGPoint {
                CGPoint(x: bounds.width / 2 + point.horizontal * scale, y: bounds.height / 2 + point.vertical * scale)
            }
            for batch in frame.batches(size: size, scale: scale) {
                var path = Path()
                for mark in batch.marks {
                    switch mark {
                    case .line(let line):
                        path.move(to: position(line.start))
                        path.addLine(to: position(line.end))
                    case .dot(let dot):
                        let center = position(dot.point)
                        path.addEllipse(
                            in: CGRect(
                                x: center.x - dot.radius, y: center.y - dot.radius, width: dot.radius * 2,
                                height: dot.radius * 2))
                    }
                }
                switch batch.kind {
                case .lines: context.stroke(path, with: shading(batch), lineWidth: size == .inline ? 0.5 : 0.75)
                case .dots: context.fill(path, with: shading(batch))
                }
            }
        }
    }
}

#Preview("Processing patterns") {
    VStack(spacing: 12) {
        ForEach(ThinkingOrbState.allCases, id: \.self) { state in
            HStack {
                Text(state.rawValue.capitalized)
                Spacer()
                ThinkingOrb(state: state, size: .inline)
                ThinkingOrb(state: state)
            }
        }
    }
    .padding()
}
