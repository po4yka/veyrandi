import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

@MainActor
enum NativeLockComposition {
    static func session() -> AppLockSession {
        let stored = UserDefaults.standard.string(forKey: preferenceKey)
        let preference = stored.map { AppLockPreference(rawValue: $0) ?? .immediate } ?? .disabled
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
                    preference: args.contains("-native-test-lock-enabled") ? .immediate : preference)
            }
        #endif
        return AppLockSession(authenticator: LocalDeviceAuthenticator(), preference: preference)
    }

    static func persist(_ preference: AppLockPreference) {
        UserDefaults.standard.set(preference.rawValue, forKey: preferenceKey)
    }

    static func storedAuthenticationEnabled() -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: preferenceKey) else { return false }
        return (AppLockPreference(rawValue: stored) ?? .immediate) == .immediate
    }

    private static var preferenceKey: String {
        #if DEBUG
            if let testStoreID { return "native.test.\(testStoreID.uuidString).app-lock" }
        #endif
        return "native.app-lock"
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
