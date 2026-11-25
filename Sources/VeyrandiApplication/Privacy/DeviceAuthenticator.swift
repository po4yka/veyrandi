public enum DeviceAuthenticationResult: Hashable, Sendable {
    case authenticated
    case cancelled
    case unavailable
    case failed
}

public enum DeviceAuthenticationMethod: Hashable, Sendable {
    case faceID
    case touchID
    case passcode
}

@MainActor
public protocol DeviceAuthenticator: AnyObject, Sendable {
    var method: DeviceAuthenticationMethod { get }
    func authenticate(reason: String) async -> DeviceAuthenticationResult
    func cancel()
}
