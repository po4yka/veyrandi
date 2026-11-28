import Foundation
import Synchronization

public enum NativeFailureLog {
    public typealias Sink = @Sendable (_ stage: String, _ domain: String, _ code: Int) -> Void

    private static let sink = Mutex<Sink?>(nil)

    public static func install(_ value: @escaping Sink) {
        sink.withLock { $0 = value }
    }

    public static func record(_ stage: String, _ error: any Error) {
        guard !(error is CancellationError) else { return }
        let bridged = error as NSError
        let current = sink.withLock { $0 }
        current?(stage, bridged.domain, bridged.code)
    }
}
