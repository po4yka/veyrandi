#if canImport(LocalAuthentication)
    import Foundation
    import LocalAuthentication
    public import VeyrandiApplication

    /// Uses the system's device-owner policy, including its device passcode fallback.
    @MainActor
    public final class LocalDeviceAuthenticator: DeviceAuthenticator {
        private var context: LAContext?

        public init() {}

        public var method: DeviceAuthenticationMethod {
            let probe = LAContext()
            guard probe.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else {
                return .passcode
            }
            switch probe.biometryType {
            case .faceID: return .faceID
            case .touchID: return .touchID
            default: return .passcode
            }
        }

        public func authenticate(reason: String) async -> DeviceAuthenticationResult {
            guard !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .failed }
            cancel()
            let attempt = LAContext()
            var error: NSError?
            guard attempt.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
                return .unavailable
            }
            context = attempt
            let result = await withCheckedContinuation { continuation in
                attempt.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
                    let result: DeviceAuthenticationResult
                    if success {
                        result = .authenticated
                    } else if Self.wasCancelled(error) {
                        result = .cancelled
                    } else {
                        result = .failed
                    }
                    continuation.resume(returning: result)
                }
            }
            if context === attempt { context = nil }
            return result
        }

        private nonisolated static func wasCancelled(_ error: (any Error)?) -> Bool {
            guard let error = error as? LAError else { return false }
            return [.userCancel, .appCancel, .systemCancel].contains(error.code)
        }

        public func cancel() {
            context?.invalidate()
            context = nil
        }
    }
#endif
