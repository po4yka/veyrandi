#if os(iOS)
    import Foundation
    public import SwiftUI
    import VeyrandiApplication

    private struct NativeSyncSessionKey: EnvironmentKey {
        static let defaultValue: NativeSyncSession? = nil
    }

    public extension EnvironmentValues {
        var nativeSyncSession: NativeSyncSession? {
            get { self[NativeSyncSessionKey.self] }
            set { self[NativeSyncSessionKey.self] = newValue }
        }
    }

    public extension View {
        /// Provides the session and syncs when the app becomes active, after a local save, and every two minutes
        /// while the app is active and not in Low Power Mode. A save never waits for sync.
        @MainActor
        func nativeSync(_ session: NativeSyncSession?, generation: UInt64?) -> some View {
            environment(\.nativeSyncSession, session)
                .modifier(NativeSyncTriggers(session: session, generation: generation))
        }
    }

    private struct NativeSyncTriggers: ViewModifier {
        let session: NativeSyncSession?
        let generation: UInt64?
        @Environment(\.scenePhase) private var phase

        func body(content: Content) -> some View {
            content
                .task(id: session.map(ObjectIdentifier.init)) { await session?.load() }
                .task(id: Trigger(phase: phase, generation: generation, session: session.map(ObjectIdentifier.init))) {
                    guard phase == .active, let session else { return }
                    // A short pause joins the saves of one burst into one upload.
                    try? await Task.sleep(for: .seconds(2))
                    while !Task.isCancelled {
                        await session.sync()
                        // Low Power Mode keeps the sync after a save and stops the periodic one.
                        guard
                            let interval = NativeSyncSchedule.pollInterval(
                                lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
                        else { return }
                        try? await Task.sleep(for: interval)
                    }
                }
        }

        private struct Trigger: Hashable {
            let phase: ScenePhase
            let generation: UInt64?
            let session: ObjectIdentifier?
        }
    }
#endif
