import UIKit
import VeyrandiUI

@MainActor
enum NativeAppIconComposition {
    static let shared: NativeAppIconSession? =
        UIApplication.shared.supportsAlternateIcons ? NativeAppIconSession(system: NativeApplicationIcon()) : nil
}

private struct NativeApplicationIcon: NativeAppIconSystem {
    var alternateIconName: String? { UIApplication.shared.alternateIconName }

    func setAlternateIconName(_ alternateIconName: String?) async throws {
        try await UIApplication.shared.setAlternateIconName(alternateIconName)
    }
}
