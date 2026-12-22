public import Observation
public import SwiftUI
public import VeyrandiApplication
import VeyrandiPresentation

@MainActor @Observable
public final class NativeLifeActivityBridge {
    public private(set) var started: Set<SystemSurfaceLifeActivityTarget> = []
    public var available = true

    public init() {}

    public func start(_ target: SystemSurfaceLifeActivityTarget) { started.insert(target) }

    public func stop(_ target: SystemSurfaceLifeActivityTarget) { started.remove(target) }

    public func stop(_ targets: some Sequence<SystemSurfaceLifeActivityTarget>) {
        started.subtract(targets)
    }

    public func restore(_ targets: some Sequence<SystemSurfaceLifeActivityTarget>) {
        started.formUnion(targets)
    }
}

extension EnvironmentValues {
    @Entry public var nativeLifeActivities: NativeLifeActivityBridge?
}

#if os(iOS)
    struct NativeLifeActivityButton: View {
        let target: SystemSurfaceLifeActivityTarget
        let identifier: String
        @Environment(\.nativeLifeActivities) private var bridge

        var body: some View {
            if let bridge {
                let running = bridge.started.contains(target)
                Button {
                    if running { bridge.stop(target) } else { bridge.start(target) }
                } label: {
                    Text.shell(running ? "Stop Lock Screen activity" : "Show on Lock Screen").frame(minHeight: 44)
                }
                .disabled(!running && !bridge.available)
                .accessibilityIdentifier(identifier)
                if !bridge.available {
                    Text.shell("Live Activities are off. Turn them on in Settings.")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier(identifier + ".off")
                }
            }
        }
    }
#endif
