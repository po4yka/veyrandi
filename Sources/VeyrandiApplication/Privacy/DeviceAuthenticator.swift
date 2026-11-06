/// A device authentication outcome. It never grants financial write authority.
public enum DeviceAuthenticationResult: Hashable, Sendable {
    case authenticated
    case cancelled
    case unavailable
    case failed
}

/// The method that the system offers first. A biometric method falls back to the device passcode in the system prompt.
public enum DeviceAuthenticationMethod: Hashable, Sendable {
    case faceID
    case touchID
    case passcode
}

/// The platform seam for one device-owner authentication request.
@MainActor
public protocol DeviceAuthenticator: AnyObject, Sendable {
    /// Reading the method never shows a system prompt.
    var method: DeviceAuthenticationMethod { get }
    func authenticate(reason: String) async -> DeviceAuthenticationResult
    func cancel()
}
