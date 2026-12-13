#if os(iOS)
    import SwiftUI

    struct LumenUnitPhase: ViewModifier {
        @Environment(\.lifeTimeUnit) private var unit
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.animatesUnitRing) private var animatesRing
        @State private var shown: Bool?
        @State private var center = CGPoint.zero

        func body(content: Content) -> some View {
            let started = animatesRing && shell?.lifeTimeUnit == unit ? shell?.unitRingStarted : nil
            content
                .environment(\.lifeTimeUnit, started == nil ? unit : shown ?? unit)
                .onGeometryChange(for: CGPoint.self) {
                    let frame = $0.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: {
                    center = $0
                }
                .onAppear { shown = unit }
                .onChange(of: unit) { _, next in
                    if started == nil { shown = next }
                }
                .task(id: started) {
                    guard let started, let shell, let origin = shell.unitRingOrigin, !shell.unitRingFrame.isEmpty else {
                        shown = unit
                        return
                    }
                    let reach = LumenUnitRingBand.reach(from: origin, in: shell.unitRingFrame)
                    let part = min(hypot(center.x - origin.x, center.y - origin.y) / reach, 1)
                    let elapsed = Date().timeIntervalSince(started)
                    let wait =
                        Motion.seconds(Motion.lumenDuration) * Motion.settleTime(reaching: unit ? part : 1 - part)
                        - elapsed
                    do {
                        if wait > 0 { try await Task.sleep(for: .seconds(wait)) }
                    } catch {
                        return
                    }
                    guard !Task.isCancelled else { return }
                    withAnimation(Motion.settle(Motion.short)) { shown = unit }
                }
        }
    }

    extension View {
        func lumenUnitPhase() -> some View { modifier(LumenUnitPhase()) }
    }
#endif
