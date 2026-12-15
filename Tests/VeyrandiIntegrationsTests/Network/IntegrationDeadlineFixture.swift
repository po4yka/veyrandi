import Synchronization

@testable import VeyrandiIntegrations

final class IntegrationDeadlineFixture: Sendable {
    private struct State {
        var callback: (@Sendable () -> Void)?
        var active = false
        var cancellations = 0
    }
    private let state = Mutex(State())
    private let onSchedule: @Sendable () -> Void
    private let scheduled = AsyncStream<Void>.makeStream()

    init(onSchedule: @escaping @Sendable () -> Void = {}) { self.onSchedule = onSchedule }

    var active: Bool { state.withLock { $0.active } }
    var cancellations: Int { state.withLock { $0.cancellations } }
    var deadline: IntegrationDeadline {
        .init { callback in
            self.state.withLock {
                $0.callback = callback; $0.active = true
            }
            self.onSchedule()
            self.scheduled.continuation.yield(())
            return {
                self.state.withLock {
                    $0.active = false; $0.cancellations += 1
                }
            }
        }
    }

    func waitForSchedule() async {
        var iterator = scheduled.stream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func expire() {
        let callback = state.withLock { $0.callback }
        callback?()
    }
}

extension Task where Failure == any Error {
    var valueOrCancel: Success {
        get async throws {
            try await withTaskCancellationHandler {
                try await value
            } onCancel: {
                cancel()
            }
        }
    }
}
