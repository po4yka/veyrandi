import Testing
import VeyrandiApplication
import VeyrandiUI

@MainActor
@Suite("Native lock timing and app switcher")
struct NativeLockTimingTests {
    private final class Clock {
        var instant = ContinuousClock.now
    }

    @MainActor
    private final class Authenticator: DeviceAuthenticator {
        var result: DeviceAuthenticationResult
        private(set) var requests = 0
        init(_ result: DeviceAuthenticationResult) { self.result = result }
        func authenticate(reason: String) async -> DeviceAuthenticationResult {
            requests += 1
            return result
        }
        var method: DeviceAuthenticationMethod { .passcode }
        func cancel() {}
    }

    private func unlocked(_ preference: AppLockPreference, clock: Clock) async -> AppLockSession {
        let session = AppLockSession(
            authenticator: Authenticator(.authenticated), preference: preference, now: { clock.instant })
        await session.unlock(reason: "test")
        #expect(!session.isLocked)
        return session
    }

    @Test("A return within the delay stays open, and the scene is covered while away")
    func withinDelay() async {
        let clock = Clock()
        let session = await unlocked(.afterOneMinute, clock: clock)
        session.sceneWillDeactivate()
        session.sceneDidEnterBackground()
        #expect(!session.isLocked)
        #expect(session.shouldCover)
        clock.instant += .seconds(59)
        session.sceneDidActivate()
        #expect(!session.isLocked)
        #expect(!session.shouldCover)
    }

    @Test(
        "A return at the delay locks, and each return starts a new delay",
        arguments: [
            (AppLockPreference.afterOneMinute, 60), (.afterFiveMinutes, 300), (.afterFifteenMinutes, 900),
        ])
    func atDelay(preference: AppLockPreference, seconds: Int) async {
        let clock = Clock()
        let session = await unlocked(preference, clock: clock)
        session.sceneDidEnterBackground()
        clock.instant += .seconds(seconds - 1)
        session.sceneDidActivate()
        #expect(!session.isLocked)
        session.sceneDidEnterBackground()
        clock.instant += .seconds(seconds)
        session.sceneDidActivate()
        #expect(session.isLocked)
        #expect(session.shouldCover)
    }

    @Test("Immediately locks on leaving, and every delayed choice starts closed after a restart")
    func immediateAndRestart() async {
        let immediate = await unlocked(.immediate, clock: Clock())
        immediate.sceneWillDeactivate()
        #expect(immediate.isLocked)
        let restarted = AppLockSession(
            authenticator: Authenticator(.authenticated), preference: .afterFifteenMinutes, now: { .now })
        #expect(restarted.isLocked)
    }

    @Test("A change of timing needs authentication and starts no lock from the prompt")
    func changeTiming() async {
        let clock = Clock()
        let authenticator = Authenticator(.failed)
        let session = AppLockSession(authenticator: authenticator, preference: .afterOneMinute, now: { clock.instant })
        #expect(await session.setPreference(.afterFifteenMinutes, reason: "test") == false)
        #expect(session.preference == .afterOneMinute)
        authenticator.result = .authenticated
        session.sceneWillDeactivate()
        clock.instant += .seconds(120)
        #expect(await session.setPreference(.immediate, reason: "test"))
        session.sceneDidActivate()
        #expect(session.preference == .immediate)
        #expect(!session.isLocked)
    }

    @Test("Turning on Hide in the app switcher asks nothing; turning it off asks for the owner")
    func appSwitcher() async {
        let authenticator = Authenticator(.failed)
        let session = AppLockSession(authenticator: authenticator, now: { .now })
        #expect(!session.hidesInAppSwitcher)
        #expect(await session.setHidesInAppSwitcher(true, reason: "test"))
        #expect(authenticator.requests == 0)
        #expect(await session.setHidesInAppSwitcher(false, reason: "test") == false)
        #expect(session.hidesInAppSwitcher)
        authenticator.result = .authenticated
        #expect(await session.setHidesInAppSwitcher(false, reason: "test"))
        #expect(!session.hidesInAppSwitcher)
    }

    @Test("The prompt for the app switcher choice does not leave the app locked")
    func appSwitcherPromptKeepsTheAppOpen() async {
        let session = AppLockSession(
            authenticator: Authenticator(.authenticated), preference: .immediate, hidesInAppSwitcher: true,
            now: { .now })
        await session.unlock(reason: "test")
        session.sceneWillDeactivate()
        #expect(session.isLocked)
        #expect(await session.setHidesInAppSwitcher(false, reason: "test"))
        session.sceneDidActivate()
        #expect(!session.isLocked)
    }

    @Test("A long passcode entry does not lock the app again after it unlocks")
    func longUnlockStaysOpen() async {
        let clock = Clock()
        let session = AppLockSession(
            authenticator: Authenticator(.authenticated), preference: .afterOneMinute, now: { clock.instant })
        session.sceneWillDeactivate()
        clock.instant += .seconds(120)
        await session.unlock(reason: "test")
        session.sceneDidActivate()
        #expect(!session.isLocked)
    }

    @Test("An enabled lock does not accept a device that cannot authenticate")
    func enabledLockNeedsAuthentication() async {
        let session = AppLockSession(
            authenticator: Authenticator(.unavailable), preference: .immediate, hidesInAppSwitcher: true, now: { .now })
        #expect(await session.setHidesInAppSwitcher(false, reason: "test") == false)
        #expect(session.hidesInAppSwitcher)
    }

    @Test("A device with no passcode can still turn the app switcher choice off")
    func appSwitcherWithoutPasscode() async {
        let session = AppLockSession(
            authenticator: Authenticator(.unavailable), hidesInAppSwitcher: true, now: { .now })
        #expect(await session.setHidesInAppSwitcher(false, reason: "test"))
        #expect(!session.hidesInAppSwitcher)
        #expect(session.status == nil)
    }
}
