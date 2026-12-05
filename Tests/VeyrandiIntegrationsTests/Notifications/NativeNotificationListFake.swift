import Synchronization
import VeyrandiIntegrations

final class NativeNotificationListFake: NativeNotificationList {
    private struct State {
        var pending: [String]
        var delivered: [String]
    }

    private let state: Mutex<State>

    init(pending: [String], delivered: [String]) {
        state = Mutex(State(pending: pending, delivered: delivered))
    }

    var pending: [String] { state.withLock { $0.pending } }
    var delivered: [String] { state.withLock { $0.delivered } }

    func add(pending: String, delivered: String) {
        state.withLock {
            $0.pending.append(pending)
            $0.delivered.append(delivered)
        }
    }

    func pendingIdentifiers() async -> [String] { pending }
    func deliveredIdentifiers() async -> [String] { delivered }

    func removePending(_ identifiers: [String]) {
        state.withLock { $0.pending.removeAll(where: identifiers.contains) }
    }

    func removeDelivered(_ identifiers: [String]) {
        state.withLock { $0.delivered.removeAll(where: identifiers.contains) }
    }
}
