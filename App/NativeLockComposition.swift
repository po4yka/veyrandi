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
                let results = args[resultIndex].split(separator: ",").map { value -> DeviceAuthenticationResult in
                    switch value {
                    case "authenticated": .authenticated
                    case "cancelled": .cancelled
                    case "failed": .failed
                    default: .unavailable
                    }
                }
                return AppLockSession(
                    authenticator: NativeTestAuthenticator(results: results, method: testMethod(args)),
                    preference: args.contains("-native-test-lock-enabled") ? .immediate : preference,
                    hidesInAppSwitcher: hidesInAppSwitcher, now: { .now })
            }
        #endif
        return AppLockSession(
            authenticator: LocalDeviceAuthenticator(), preference: preference, hidesInAppSwitcher: hidesInAppSwitcher,
            now: { .now })
    }

    static func persist(_ preference: AppLockPreference, namespace: UUID?) {
        UserDefaults.standard.set(preference.rawValue, forKey: preferenceKey(namespace: namespace))
    }

    static func persist(hidesInAppSwitcher: Bool, namespace: UUID?) {
        UserDefaults.standard.set(hidesInAppSwitcher, forKey: appSwitcherKey(namespace: namespace))
    }

    nonisolated static func storedAuthenticationEnabled(namespace: UUID?) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: preferenceKey(namespace: namespace)) else {
            return false
        }
        return (AppLockPreference(rawValue: stored) ?? .immediate).isEnabled
    }

    private nonisolated static func preferenceKey(namespace: UUID?) -> String {
        scoped(namespace).map { "native.space.\($0.uuidString).app-lock" } ?? "native.app-lock"
    }

    private static func appSwitcherKey(namespace: UUID?) -> String {
        scoped(namespace).map { "native.space.\($0.uuidString).app-switcher" } ?? "native.app-switcher"
    }

    private nonisolated static func scoped(_ namespace: UUID?) -> UUID? {
        #if DEBUG
            namespace ?? testStoreID
        #else
            namespace
        #endif
    }

    #if DEBUG
        private static func testMethod(_ args: [String]) -> DeviceAuthenticationMethod {
            guard let index = args.firstIndex(of: "-native-test-biometry"), args.indices.contains(index + 1) else {
                return .passcode
            }
            switch args[index + 1] {
            case "faceID": return .faceID
            case "touchID": return .touchID
            default: return .passcode
            }
        }

        private nonisolated static var testStoreID: UUID? {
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
        private var results: [DeviceAuthenticationResult]
        private var generation: UInt = 0

        let method: DeviceAuthenticationMethod

        init(results: [DeviceAuthenticationResult], method: DeviceAuthenticationMethod) {
            self.results = results
            self.method = method
        }

        func authenticate(reason: String) async -> DeviceAuthenticationResult {
            let ticket = generation
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return .cancelled }
            guard ticket == generation else { return .cancelled }
            return results.count > 1 ? results.removeFirst() : results.first ?? .unavailable
        }

        func cancel() { generation &+= 1 }
    }
#endif
