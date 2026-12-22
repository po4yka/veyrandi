import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct SystemSurfaceLifeActivityHost: ViewModifier {
    private struct Trigger: Hashable {
        let book: NativeLifeBook?
        let started: Set<SystemSurfaceLifeActivityTarget>
        let spaceID: UUID?
        let locked: Bool
        let active: Bool
    }

    let life: NativeLifeSession?
    let spaceID: UUID?
    let lock: AppLockSession
    @State private var bridge = NativeLifeActivityBridge()
    @State private var restored = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.nativeOverviewReferenceDate) private var referenceDate

    private var trigger: Trigger {
        Trigger(
            book: life?.book, started: bridge.started, spaceID: spaceID,
            locked: lock.preference.isEnabled || lock.isLocked, active: scenePhase == .active)
    }

    func body(content: Content) -> some View {
        content
            .environment(\.nativeLifeActivities, bridge)
            .task(id: trigger) { await sync(trigger) }
    }

    private func sync(_ trigger: Trigger) async {
        bridge.locked = trigger.locked
        if !restored {
            restored = true
            bridge.restore(SystemSurfaceLifeActivityKit.running())
            return
        }
        let now = referenceDate ?? Date()
        let timeZone = TimeZone.current
        var desired: [SystemSurfaceLifeActivityKit.Desired] = []
        var finished: [SystemSurfaceLifeActivityTarget] = []
        if let book = trigger.book, let spaceID = trigger.spaceID,
            let today = SystemSurfaceDisplay.financialDay(now, timeZone: timeZone)
        {
            for target in trigger.started {
                if let content = SystemSurfaceLifeActivity.content(target, in: book, today: today, now: now) {
                    if !trigger.locked { desired.append(.init(target: target, spaceID: spaceID, content: content)) }
                } else {
                    finished.append(target)
                }
            }
        }
        bridge.stop(finished)
        let outcome = await SystemSurfaceLifeActivityKit.apply(
            desired, now: now, timeZone: timeZone, foreground: UIApplication.shared.applicationState == .active)
        bridge.available = outcome.available
        bridge.stop(outcome.failed)
    }
}

extension View {
    func lifeActivities(life: NativeLifeSession?, spaceID: UUID?, lock: AppLockSession) -> some View {
        modifier(SystemSurfaceLifeActivityHost(life: life, spaceID: spaceID, lock: lock))
    }
}
