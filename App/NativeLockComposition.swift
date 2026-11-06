import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

@MainActor
enum NativeLockComposition {
    static func session(namespace: UUID?) -> AppLockSession {
        let stored = UserDefaults.standard.string(forKey: preferenceKey(namespace: namespace))
        let preference = stored.map { AppLockPreference(rawValue: $0) ?? .immediate } ?? .disabled
        let hidesInAppSwitcher = UserDefaults.standard.bool(forKey: appSwitcherKey(namespace: namespace))
        #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            let resultIndex = args.firstIndex(of: "-native-test-auth").map { $0 + 1 }
            if testStoreID != nil, let resultIndex, args.indices.contains(resultIndex) {
                let result: DeviceAuthenticationResult
                switch args[resultIndex] {
                case "authenticated": result = .authenticated
                case "cancelled": result = .cancelled
                case "failed": result = .failed
                default: result = .unavailable
                }
                return AppLockSession(
                    authenticator: NativeTestAuthenticator(result: result),
                    preference: args.contains("-native-test-lock-enabled") ? .immediate : preference,
                    hidesInAppSwitcher: hidesInAppSwitcher)
            }
        #endif
        return AppLockSession(
            authenticator: LocalDeviceAuthenticator(), preference: preference, hidesInAppSwitcher: hidesInAppSwitcher)
    }

    static func persist(_ preference: AppLockPreference, namespace: UUID?) {
        UserDefaults.standard.set(preference.rawValue, forKey: preferenceKey(namespace: namespace))
    }

    static func persist(hidesInAppSwitcher: Bool, namespace: UUID?) {
        UserDefaults.standard.set(hidesInAppSwitcher, forKey: appSwitcherKey(namespace: namespace))
    }

    static func storedAuthenticationEnabled(namespace: UUID?) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: preferenceKey(namespace: namespace)) else {
            return false
        }
        return (AppLockPreference(rawValue: stored) ?? .immediate).isEnabled
    }

    private static func preferenceKey(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).app-lock" } ?? "native.app-lock"
    }

    private static func appSwitcherKey(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).app-switcher" } ?? "native.app-switcher"
    }

    #if DEBUG
        /// Test authentication is restricted to the explicitly isolated test-store namespace.
        private static var testStoreID: UUID? {
            let args = ProcessInfo.processInfo.arguments
            guard let index = args.firstIndex(of: "-native-test-store"), args.indices.contains(index + 1) else {
                return nil
            }
            return UUID(uuidString: args[index + 1])
        }
    #endif
}

#if DEBUG
    @MainActor
    private final class NativeTestAuthenticator: DeviceAuthenticator {
        private let result: DeviceAuthenticationResult
        private var generation: UInt = 0

        init(result: DeviceAuthenticationResult) { self.result = result }

        func authenticate(reason: String) async -> DeviceAuthenticationResult {
            let ticket = generation
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return .cancelled }
            guard ticket == generation else { return .cancelled }
            return result
        }

        func cancel() { generation &+= 1 }
    }
#endif
