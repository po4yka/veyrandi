import SwiftUI
import VeyrandiCore
import VeyrandiUI

extension NativeAppView {
    var exampleBanner: some View {
        NativeOverviewDemoBanner(action: leaveExample, disabled: opening || leavingExample)
    }

    var exampleNotice: some View {
        NativeOverviewDemoBanner(
            action: leaveExample, disabled: ledger == nil || opening || leavingExample, inRoot: true)
    }

    func leaveExample() {
        guard let demoAction, !opening, !leavingExample else { return }
        leavingExample = true
        Task {
            do {
                for session in exampleNotifications {
                    guard await session.retire() else {
                        throw DomainValidationError.invalidState("example notification cleanup failed")
                    }
                }
                try await demoAction()
            } catch {
                NativeStoreLog.failure("example exit", error)
                leavingExample = false; exitFailed = true
            }
        }
    }

    func requestExampleReset() {
        guard let resetExample, !opening, !leavingExample else { return }
        leavingExample = true
        Task {
            defer { leavingExample = false }
            for session in exampleNotifications {
                guard await session.retire() else {
                    NativeStoreLog.failure("example reset", DomainValidationError.invalidState("notification cleanup"))
                    return
                }
            }
            await resetExample()
        }
    }
}
