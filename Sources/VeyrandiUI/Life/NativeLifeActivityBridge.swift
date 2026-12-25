public import Observation
public import SwiftUI
public import VeyrandiApplication
import VeyrandiPresentation

@MainActor @Observable
public final class NativeLifeActivityBridge {
    public private(set) var started: Set<SystemSurfaceLifeActivityTarget> = []
    public var available = true
    public var locked = false

    public init() {}

    public func shows(_ target: SystemSurfaceLifeActivityTarget) -> Bool { !locked && started.contains(target) }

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
                let running = bridge.shows(target)
                Button {
                    if running { bridge.stop(target) } else { bridge.start(target) }
                } label: {
                    Text.shell(running ? "Remove from Lock Screen" : "Show on Lock Screen")
                }
                .buttonStyle(.actionCapsule)
                .disabled(bridge.locked || (!running && !bridge.available))
                .accessibilityIdentifier(identifier)
                if bridge.locked || !bridge.available {
                    Text.shell(
                        bridge.locked
                            ? "Not available while the app lock is on."
                            : "Live Activities are off. Turn them on in Settings."
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier(identifier + ".off")
                }
            }
        }
    }
#endif
