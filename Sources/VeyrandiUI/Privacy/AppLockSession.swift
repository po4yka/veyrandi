public import Observation
public import VeyrandiApplication

/// Optional device-owner authentication. The app persists this explicit preference.
public enum AppLockPreference: String, Codable, Hashable, Sendable {
    case disabled
    case immediate
}

/// Presentation protection does not own or discard navigation or financial drafts.
@MainActor @Observable
public final class AppLockSession {
    public private(set) var preference: AppLockPreference
    public private(set) var isLocked: Bool
    public private(set) var isAuthenticating = false
    public private(set) var status: DeviceAuthenticationResult?
    public private(set) var isSceneActive = true
    private let authenticator: any DeviceAuthenticator
    private var generation: UInt = 0

    public init(authenticator: any DeviceAuthenticator, preference: AppLockPreference = .disabled) {
        self.authenticator = authenticator
        self.preference = preference
        self.isLocked = preference == .immediate
    }

    public var shouldCover: Bool {
        preference == .immediate && (isLocked || !isSceneActive)
    }

    public func unlock(reason: String) async {
        guard isLocked, preference == .immediate else { return }
        guard let attempt = await authenticate(reason: reason), attempt.generation == generation,
            attempt.result == .authenticated
        else { return }
        isLocked = false
    }

    /// A preference change is committed only after fresh device-owner authentication.
    public func setPreference(_ preference: AppLockPreference, reason: String) async -> Bool {
        guard preference != self.preference else { return true }
        guard let attempt = await authenticate(reason: reason), attempt.generation == generation,
            attempt.result == .authenticated
        else { return false }
        self.preference = preference
        isLocked = false
        return true
    }

    public func lockNow() {
        guard preference == .immediate else { return }
        isLocked = true
        invalidateAttempt()
    }

    /// System authentication can itself make the scene inactive. Cover it without abandoning that request.
    public func sceneWillDeactivate() {
        isSceneActive = false
        if preference == .immediate { isLocked = true }
    }

    public func sceneDidEnterBackground() {
        isSceneActive = false
        if preference == .immediate { isLocked = true }
        invalidateAttempt()
    }

    public func sceneDidActivate() {
        isSceneActive = true
    }

    /// A changed principal or access generation cannot reuse a completion from the previous request.
    public func invalidateAccess() {
        if preference == .immediate { isLocked = true }
        invalidateAttempt()
    }

    public func cancelAuthentication() {
        guard isAuthenticating else { return }
        invalidateAttempt()
        status = .cancelled
    }

    private func invalidateAttempt() {
        generation &+= 1
        if isAuthenticating { authenticator.cancel() }
        isAuthenticating = false
        status = nil
    }

    private func cancelAuthentication(expected: UInt) {
        guard generation == expected else { return }
        cancelAuthentication()
    }

    private func authenticate(reason: String) async -> (result: DeviceAuthenticationResult, generation: UInt)? {
        guard !isAuthenticating else { return nil }
        guard !Task.isCancelled else {
            status = .cancelled
            return (.cancelled, generation)
        }
        generation &+= 1
        let expected = generation
        isAuthenticating = true
        status = nil
        let result = await withTaskCancellationHandler {
            await authenticator.authenticate(reason: reason)
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.cancelAuthentication(expected: expected)
            }
        }
        guard expected == generation else { return nil }
        isAuthenticating = false
        if Task.isCancelled {
            status = .cancelled
            return (.cancelled, generation)
        }
        status = result == .authenticated ? nil : result
        return (result, expected)
    }
}
