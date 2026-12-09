import Foundation
import Testing
import VeyrandiApplication
import VeyrandiUI

@MainActor
@Suite("Native device-owner lock")
struct NativeLockSessionTests {
    @Test("An explicitly enabled lock starts closed without disclosing a destination")
    func enabledLaunchIsLocked() {
        let authentication = ImmediateLockAuthenticator(result: .authenticated)
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        #expect(session.isLocked)
        #expect(session.preference == .immediate)
        #expect(!session.isAuthenticating)
        #expect(authentication.requests == 0)
    }

    @Test("Normal opening stays the default")
    func defaultOpeningIsUnlocked() {
        let session = AppLockSession(authenticator: ImmediateLockAuthenticator(result: .unavailable), now: { .now })
        #expect(!session.isLocked)
        #expect(session.preference == .disabled)
    }
}

@MainActor
private final class ImmediateLockAuthenticator: DeviceAuthenticator {
    let result: DeviceAuthenticationResult
    private(set) var requests = 0

    init(result: DeviceAuthenticationResult) {
        self.result = result
    }

    func authenticate(reason: String) async -> DeviceAuthenticationResult {
        requests += 1
        return result
    }

    func cancel() {}
    var method: DeviceAuthenticationMethod = .passcode
}

@MainActor
@Suite("Native lock lifecycle and stale authentication")
struct NativeLockLifecycleTests {
    @Test(
        "Cancelled, failed and unavailable authentication keep the lock",
        arguments: [
            DeviceAuthenticationResult.cancelled, .failed, .unavailable,
        ])
    func rejectedAuthenticationKeepsLock(result: DeviceAuthenticationResult) async {
        let session = AppLockSession(
            authenticator: ImmediateLockAuthenticator(result: result), preference: .immediate, now: { .now })
        await session.unlock(reason: "Unlock test")
        #expect(session.isLocked)
        #expect(session.shouldCover)
        #expect(!session.isAuthenticating)
        #expect(session.status == result)
    }

    @Test("Authenticated unlocking does not change navigation or an existing sheet")
    func authenticatedUnlockKeepsContext() async throws {
        let shell = ShellState(space: try acceptedShellSpace(name: "Private book"), now: Date())
        shell.open(.analytics(.askAI))
        shell.present(.add, from: "shell.toolbar.add")
        let session = AppLockSession(
            authenticator: ImmediateLockAuthenticator(result: .authenticated), preference: .immediate, now: { .now })
        await session.unlock(reason: "Unlock test")
        #expect(!session.isLocked)
        #expect(!session.shouldCover)
        #expect(session.status == nil)
        #expect(shell.path(for: .analytics) == [.analytics(.askAI)])
        #expect(shell.sheet == .add)
    }

    @Test("The gate names the method that the device offers now")
    func gateMethodFollowsTheDevice() async {
        let authenticator = ImmediateLockAuthenticator(result: .authenticated)
        authenticator.method = .faceID
        let session = AppLockSession(authenticator: authenticator, preference: .immediate, now: { .now })
        #expect(session.authenticationMethod == .faceID)
        authenticator.method = .touchID
        session.sceneWillDeactivate()
        session.sceneDidActivate()
        #expect(session.authenticationMethod == .touchID)

        let disabled = ImmediateLockAuthenticator(result: .authenticated)
        disabled.method = .faceID
        let enabling = AppLockSession(authenticator: disabled, now: { .now })
        #expect(enabling.authenticationMethod == .passcode)
        #expect(await enabling.setPreference(.immediate, reason: "Enable"))
        #expect(enabling.authenticationMethod == .faceID)
    }

    @Test("The enabled lock covers immediately on scene deactivation")
    func deactivationCoversImmediately() async {
        let session = AppLockSession(
            authenticator: ImmediateLockAuthenticator(result: .authenticated), preference: .immediate, now: { .now })
        await session.unlock(reason: "Unlock test")
        session.sceneWillDeactivate()
        #expect(session.isLocked)
        #expect(session.shouldCover)
        session.sceneDidActivate()
        #expect(session.isLocked)
    }

    @Test("An own authentication prompt can deactivate without losing its completion")
    func authenticationPromptPreservesAttempt() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        let task = Task { await session.unlock(reason: "Unlock test") }
        await authentication.waitForRequests(1)
        session.sceneWillDeactivate()
        #expect(session.shouldCover)
        #expect(session.isAuthenticating)
        authentication.complete(.authenticated)
        await task.value
        #expect(!session.isLocked)
        #expect(session.shouldCover)
        session.sceneDidActivate()
        #expect(!session.shouldCover)
    }

    @Test("A late successful reply after background cannot unlock")
    func backgroundInvalidatesCompletion() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        let task = Task { await session.unlock(reason: "Unlock test") }
        await authentication.waitForRequests(1)
        session.sceneDidEnterBackground()
        session.sceneDidActivate()
        authentication.complete(.authenticated)
        await task.value
        #expect(session.isLocked)
        #expect(session.shouldCover)
        #expect(authentication.cancellations == 1)
    }

    @Test("A revoked generation cannot clear or finish a newer authentication")
    func oldCompletionKeepsNewAttempt() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        let old = Task { await session.unlock(reason: "Old test") }
        await authentication.waitForRequests(1)
        session.invalidateAccess()
        let current = Task { await session.unlock(reason: "Current test") }
        await authentication.waitForRequests(2)
        authentication.complete(.authenticated)
        await old.value
        #expect(session.isLocked)
        #expect(session.isAuthenticating)
        authentication.complete(.authenticated)
        await current.value
        #expect(!session.isLocked)
        #expect(!session.isAuthenticating)
    }

    @Test("Repeat unlock requests do not launch a second system prompt")
    func duplicateTapHasOneRequest() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        let task = Task { await session.unlock(reason: "Unlock test") }
        await authentication.waitForRequests(1)
        await session.unlock(reason: "Repeated test")
        #expect(authentication.requests == 1)
        authentication.complete(.authenticated)
        await task.value
        #expect(!session.isLocked)
    }

    @Test("Cancelling the caller invalidates the request before a successful late reply")
    func cancellationStopsDelivery() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, preference: .immediate, now: { .now })
        let task = Task { await session.unlock(reason: "Unlock test") }
        await authentication.waitForRequests(1)
        task.cancel()
        await authentication.waitForCancellation()
        authentication.complete(.authenticated)
        await task.value
        #expect(session.isLocked)
        #expect(session.status == .cancelled)
    }

    @Test("Enable and disable commit only after fresh authentication")
    func preferenceChangesNeedAuthentication() async {
        let authenticated = AppLockSession(
            authenticator: ImmediateLockAuthenticator(result: .authenticated), now: { .now })
        #expect(await authenticated.setPreference(.immediate, reason: "Enable test"))
        #expect(authenticated.preference == .immediate)
        #expect(!authenticated.isLocked)
        authenticated.lockNow()
        #expect(await authenticated.setPreference(.disabled, reason: "Disable test"))
        #expect(!authenticated.isLocked)
        #expect(authenticated.preference == .disabled)

        let cancelled = AppLockSession(
            authenticator: ImmediateLockAuthenticator(result: .cancelled), preference: .immediate, now: { .now })
        #expect(await !cancelled.setPreference(.disabled, reason: "Cancelled test"))
        #expect(cancelled.isLocked)
        #expect(cancelled.preference == .immediate)
    }

    @Test("An enabling reply after actual background does not change the preference")
    func interruptedEnablingKeepsDefault() async {
        let authentication = ControlledLockAuthenticator()
        let session = AppLockSession(authenticator: authentication, now: { .now })
        let task = Task { await session.setPreference(.immediate, reason: "Enable test") }
        await authentication.waitForRequests(1)
        session.sceneDidEnterBackground()
        authentication.complete(.authenticated)
        #expect(await !task.value)
        #expect(session.preference == .disabled)
        #expect(!session.shouldCover)
    }
}

@MainActor
private final class ControlledLockAuthenticator: DeviceAuthenticator {
    var method: DeviceAuthenticationMethod = .passcode
    private(set) var requests = 0
    private(set) var cancellations = 0
    private var replies: [CheckedContinuation<DeviceAuthenticationResult, Never>] = []
    private var requestWaiters: [(Int, CheckedContinuation<Void, Never>)] = []
    private var cancelWaiters: [CheckedContinuation<Void, Never>] = []

    func authenticate(reason: String) async -> DeviceAuthenticationResult {
        await withCheckedContinuation { continuation in
            requests += 1
            replies.append(continuation)
            let ready = requestWaiters.filter { $0.0 <= requests }
            requestWaiters.removeAll { $0.0 <= requests }
            ready.forEach { $0.1.resume() }
        }
    }

    func cancel() {
        cancellations += 1
        let waiters = cancelWaiters
        cancelWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    func waitForRequests(_ count: Int) async {
        guard requests < count else { return }
        await withCheckedContinuation { requestWaiters.append((count, $0)) }
    }

    func waitForCancellation() async {
        guard cancellations == 0 else { return }
        await withCheckedContinuation { cancelWaiters.append($0) }
    }

    func complete(_ result: DeviceAuthenticationResult) {
        replies.removeFirst().resume(returning: result)
    }
}
