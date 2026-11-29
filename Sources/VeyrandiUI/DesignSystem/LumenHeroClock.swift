#if os(iOS)
    import SwiftUI

    @MainActor
    struct LumenHeroLoop: DynamicProperty {
        @State private var appeared = false
        @State private var visible = true
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var hot = LumenHeroFlow.isHot(ProcessInfo.processInfo.thermalState)
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var moves: Bool { !reduceMotion }

        var runs: Bool {
            LumenHeroFlow.runs(
                onScreen: appeared && visible, sceneActive: scenePhase == .active, reduceMotion: reduceMotion,
                lowPower: lowPower, hot: hot)
        }

        func watch(_ content: some View) -> some View {
            let center = NotificationCenter.default
            return
                content
                .onAppear {
                    appeared = true
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                    hot = LumenHeroFlow.isHot(ProcessInfo.processInfo.thermalState)
                }
                .onDisappear { appeared = false }
                .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
                .onReceive(center.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
                }
                .onReceive(center.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
                    Task { @MainActor in hot = LumenHeroFlow.isHot(ProcessInfo.processInfo.thermalState) }
                }
        }
    }

    struct LumenHeroClock<Content: View>: View {
        private let speed: Double
        private let enabled: Bool
        private let content: (Double?) -> Content
        private var loop = LumenHeroLoop()
        @State private var flow = LumenHeroFlow()

        static var frame: Double { 1.0 / 30.0 }

        init(speed: Double = 1, enabled: Bool = true, @ViewBuilder content: @escaping (Double?) -> Content) {
            self.speed = speed
            self.enabled = enabled
            self.content = content
        }

        var body: some View {
            let moves = enabled && loop.moves
            let runs = enabled && loop.runs
            loop.watch(
                TimelineView(.animation(minimumInterval: Self.frame, paused: !runs)) { timeline in
                    content(moves ? flow.time(at: timeline.date, speed: speed) : nil)
                }
            )
            .onChange(of: runs, initial: true) { _, runs in flow.set(running: runs, speed: speed, at: .now) }
            .onChange(of: speed) { old, _ in flow.change(speed: old, at: .now) }
        }
    }
#endif
