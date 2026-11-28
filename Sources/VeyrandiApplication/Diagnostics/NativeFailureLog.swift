import Foundation

public enum NativeFailureLog {
    public static func record(_ stage: String, _ error: any Error) {
        guard !(error is CancellationError) else { return }
        let bridged = error as NSError
        NSLog(
            "%@ failed: %@ %@ %ld", stage, String(reflecting: type(of: error)), bridged.domain, bridged.code)
    }
}
