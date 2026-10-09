/// Monotonic seconds are supplied by the view's clock. This model owns no timer.
struct OrbPlayback {
    private var state: ThinkingOrbState?
    private var accumulated = 0.0
    private var startedAt: Double?

    mutating func update(state nextState: ThinkingOrbState, running: Bool, now: Double) {
        if state != nextState {
            state = nextState
            accumulated = 0
            startedAt = running ? now : nil
        } else if !running, let startedAt {
            accumulated += max(0, now - startedAt)
            self.startedAt = nil
        } else if running, startedAt == nil {
            startedAt = now
        }
    }

    /// A view can draw a new state before its change handler runs. That frame starts at phase zero.
    func elapsed(for state: ThinkingOrbState, at now: Double) -> Double {
        guard self.state == state else { return 0 }
        return accumulated + (startedAt.map { max(0, now - $0) } ?? 0)
    }
}

struct OrbActivity: Equatable {
    var requested = true
    var mounted = false
    var visible = true
    var sceneActive = true
    var reducedMotion = false

    var shouldAnimate: Bool { requested && mounted && visible && sceneActive && !reducedMotion }
}
