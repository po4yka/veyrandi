#if os(iOS)
    import Combine
    import SwiftUI

    @MainActor
    struct LumenLoopGate: DynamicProperty {
        @State private var appeared = false
        @State private var visible = true
        @State private var lowPower = false
        @State private var hot = false
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenCover) private var cover
        @Environment(\.applicationLockSession) private var lock

        var moves: Bool { !reduceMotion }

        var runs: Bool {
            #if DEBUG
                if LumenLaunchArgument.stopped.contains("hero") { return false }
            #endif
            return LumenLoop.Conditions(
                onScreen: appeared && visible, sceneActive: scenePhase == .active,
                covered: cover?.isCovered == true || lock?.shouldCover == true,
                reduceMotion: reduceMotion, lowPower: lowPower, hot: hot
            ).runs
        }

        func watch(_ content: some View) -> some View {
            let center = NotificationCenter.default
            return
                content
                .onAppear {
                    appeared = true
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
                .onDisappear { appeared = false }
                .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
                .onReceive(
                    center.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main)
                ) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
                .onReceive(
                    center.publisher(for: ProcessInfo.thermalStateDidChangeNotification).receive(on: DispatchQueue.main)
                ) { _ in
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
        }
    }

    struct LumenHeroClock<Content: View>: View {
        private let speed: Double
        private let enabled: Bool
        private let content: (Double?) -> Content
        private var gate = LumenLoopGate()
        @State private var loop = LumenLoop()
        @State private var pace: LumenHeroPace

        init(speed: Double = 1, enabled: Bool = true, @ViewBuilder content: @escaping (Double?) -> Content) {
            self.speed = speed
            self.enabled = enabled
            self.content = content
            _pace = State(initialValue: LumenHeroPace(speed: speed))
        }

        var body: some View {
            let moves = enabled && gate.moves
            let runs = enabled && gate.runs
            gate.watch(
                LumenClockView(paused: !runs) { date in
                    content(moves ? pace.time(at: loop.time(at: date)) : nil)
                }
            )
            .onChange(of: runs, initial: true) { _, runs in loop.set(running: runs, at: .now) }
            .onChange(of: speed) { _, speed in pace.change(to: speed, at: loop.time(at: .now)) }
        }
    }
#endif
