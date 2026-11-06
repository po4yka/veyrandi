public import Observation
public import VeyrandiApplication

/// Optional device-owner authentication. The app persists this explicit preference.
public enum AppLockPreference: String, Codable, Hashable, Sendable {
    case disabled
    case immediate
    case afterOneMinute
    case afterFiveMinutes
    case afterFifteenMinutes

    public var isEnabled: Bool { self != .disabled }

    /// The time away from the app that does not lock it. A restart always locks an enabled app.
    public var gracePeriod: Duration? {
        switch self {
        case .disabled: nil
        case .immediate: .zero
        case .afterOneMinute: .seconds(60)
        case .afterFiveMinutes: .seconds(300)
        case .afterFifteenMinutes: .seconds(900)
        }
    }
}

/// Presentation protection does not own or discard navigation or financial drafts.
@MainActor @Observable
public final class AppLockSession {
    public private(set) var preference: AppLockPreference
    public private(set) var isLocked: Bool
    public private(set) var isAuthenticating = false
    public private(set) var status: DeviceAuthenticationResult?
    /// The method that the gate names. Enrolment can change only while the person is outside the app.
    public private(set) var authenticationMethod = DeviceAuthenticationMethod.passcode
    public private(set) var isSceneActive = true
    /// The app switcher shows the cover while the scene is not active, also without a lock or hidden amounts.
    public private(set) var hidesInAppSwitcher: Bool
    private let authenticator: any DeviceAuthenticator
    private let now: @MainActor () -> ContinuousClock.Instant
    private var generation: UInt = 0
    private var leftAt: ContinuousClock.Instant?

    /// `now` is monotonic, so a change of the device clock cannot shorten the lock delay.
    public init(
        authenticator: any DeviceAuthenticator, preference: AppLockPreference = .disabled,
        hidesInAppSwitcher: Bool = false, now: @escaping @MainActor () -> ContinuousClock.Instant = { .now }
    ) {
        self.authenticator = authenticator
        self.preference = preference
        self.hidesInAppSwitcher = hidesInAppSwitcher
        self.now = now
        self.isLocked = preference.isEnabled
        refreshAuthenticationMethod()
    }

    public var shouldCover: Bool {
        preference.isEnabled && (isLocked || !isSceneActive)
    }

    public func unlock(reason: String) async {
        guard isLocked, preference.isEnabled else { return }
        guard let attempt = await authenticate(reason: reason), attempt.generation == generation,
            attempt.result == .authenticated
        else { return }
        isLocked = false
        leftAt = nil
    }

    /// A preference change is committed only after fresh device-owner authentication.
    public func setPreference(_ preference: AppLockPreference, reason: String) async -> Bool {
        guard preference != self.preference else { return true }
        guard let attempt = await authenticate(reason: reason), attempt.generation == generation,
            attempt.result == .authenticated
        else { return false }
        self.preference = preference
        isLocked = false
        leftAt = nil
        refreshAuthenticationMethod()
        return true
    }

    /// Turning this off discloses more, so it needs device-owner authentication. Only an app with no lock accepts a
    /// device that cannot authenticate. A success also ends the lock that its own prompt started.
    public func setHidesInAppSwitcher(_ hides: Bool, reason: String) async -> Bool {
        guard hides != hidesInAppSwitcher else { return true }
        if !hides {
            guard let attempt = await authenticate(reason: reason), attempt.generation == generation,
                attempt.result == .authenticated || (attempt.result == .unavailable && !preference.isEnabled)
            else { return false }
            status = nil
            if attempt.result == .authenticated {
                isLocked = false
                leftAt = nil
            }
        }
        hidesInAppSwitcher = hides
        return true
    }

    public func lockNow() {
        guard preference.isEnabled else { return }
        isLocked = true
        invalidateAttempt()
    }

    /// System authentication can itself make the scene inactive. Cover it without abandoning that request.
    public func sceneWillDeactivate() {
        leaveScene()
    }

    public func sceneDidEnterBackground() {
        leaveScene()
        invalidateAttempt()
    }

    public func sceneDidActivate() {
        isSceneActive = true
        refreshAuthenticationMethod()
        if let leftAt, let grace = preference.gracePeriod, now() - leftAt >= grace { isLocked = true }
        leftAt = nil
    }

    /// A changed principal or access generation cannot reuse a completion from the previous request.
    public func invalidateAccess() {
        if preference.isEnabled { isLocked = true }
        invalidateAttempt()
    }

    public func cancelAuthentication() {
        guard isAuthenticating else { return }
        invalidateAttempt()
        status = .cancelled
    }

    private func refreshAuthenticationMethod() {
        if preference.isEnabled { authenticationMethod = authenticator.method }
    }

    private func leaveScene() {
        isSceneActive = false
        if preference == .immediate { isLocked = true } else if leftAt == nil { leftAt = now() }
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
