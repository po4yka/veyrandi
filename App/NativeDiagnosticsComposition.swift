import MetricKit
import VeyrandiApplication
import VeyrandiPersistence

final class NativeDiagnosticsSubscriber: NSObject, MXMetricManagerSubscriber, Sendable {
    static let shared = NativeDiagnosticsSubscriber()

    func start() { MXMetricManager.shared.add(self) }

    nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        guard let store = NativeDiagnosticsStore.standard else { return }
        for payload in payloads {
            do {
                try store.receive(payload.jsonRepresentation(), at: payload.timeStampEnd)
            } catch {
                NativeFailureLog.record("diagnostics receive", error)
            }
        }
    }
}
