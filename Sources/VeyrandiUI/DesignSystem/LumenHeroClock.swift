#if os(iOS)
    import SwiftUI

    extension LumenLoop {
        static func isHot(_ state: ProcessInfo.ThermalState) -> Bool {
            state == .serious || state == .critical
        }

        static func runs(onScreen: Bool, sceneActive: Bool, reduceMotion: Bool, lowPower: Bool, hot: Bool) -> Bool {
            runs(
                onScreen: onScreen, sceneActive: sceneActive, covered: false, reduceMotion: reduceMotion,
                lowPower: lowPower) && !hot
        }
    }

    @MainActor
    struct LumenLoopGate: DynamicProperty {
        @State private var appeared = false
        @State private var visible = true
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var moves: Bool { !reduceMotion }

        var runs: Bool {
            LumenLoop.runs(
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
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
                .onDisappear { appeared = false }
                .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
                .onReceive(center.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
                }
                .onReceive(center.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
                    Task { @MainActor in hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState) }
                }
        }
    }

    struct LumenHeroClock<Content: View>: View {
        private let speed: Double
        private let enabled: Bool
        private let content: (Double?) -> Content
        private var gate = LumenLoopGate()
        @State private var loop = LumenLoop()
        @State private var pace = LumenHeroPace()

        static var frame: Double { 1.0 / 30.0 }

        init(speed: Double = 1, enabled: Bool = true, @ViewBuilder content: @escaping (Double?) -> Content) {
            self.speed = speed
            self.enabled = enabled
            self.content = content
        }

        var body: some View {
            let moves = enabled && gate.moves
            let runs = enabled && gate.runs
            gate.watch(
                TimelineView(.animation(minimumInterval: Self.frame, paused: !runs)) { timeline in
                    content(moves ? pace.time(at: loop.time(at: timeline.date), speed: speed) : nil)
                }
            )
            .onChange(of: runs, initial: true) { _, runs in loop.set(running: runs, at: .now) }
            .onChange(of: speed) { old, _ in pace.change(from: old, at: loop.time(at: .now)) }
        }
    }
#endif
