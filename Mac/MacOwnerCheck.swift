import Foundation
import VeyrandiApplication
import VeyrandiIntegrations

@MainActor
enum MacOwnerCheck {
    private static let authenticator = LocalDeviceAuthenticator()
    private static var checking = false

    static func passes(_ reason: String) async -> Bool {
        guard !checking else { return false }
        checking = true
        defer { checking = false }
        #if DEBUG
            if ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] != nil { return true }
        #endif
        switch await authenticator.authenticate(reason: reason) {
        case .authenticated, .unavailable: return true
        case .cancelled, .failed: return false
        }
    }
}
