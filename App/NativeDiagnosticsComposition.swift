import Foundation
import MetricKit
import VeyrandiApplication

/// Receives the crash and hang reports of the system. The store keeps them only while Diagnostics is on. The class
/// holds no state, so MetricKit can call it from any thread.
final class NativeDiagnosticsSubscriber: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    static let shared = NativeDiagnosticsSubscriber()

    func start() { MXMetricManager.shared.add(self) }

    nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        guard let store = NativeDiagnosticsStore.standard else { return }
        for payload in payloads { try? store.receive(payload.jsonRepresentation(), at: payload.timeStampEnd) }
    }
}
