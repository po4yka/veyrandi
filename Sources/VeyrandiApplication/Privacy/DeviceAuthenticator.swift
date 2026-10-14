/// A device authentication outcome. It never grants financial write authority.
public enum DeviceAuthenticationResult: Hashable, Sendable {
    case authenticated
    case cancelled
    case unavailable
    case failed
}

/// The platform seam for one device-owner authentication request.
@MainActor
public protocol DeviceAuthenticator: AnyObject, Sendable {
    func authenticate(reason: String) async -> DeviceAuthenticationResult
    func cancel()
}
