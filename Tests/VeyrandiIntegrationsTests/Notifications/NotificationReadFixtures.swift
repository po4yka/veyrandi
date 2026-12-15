import Dispatch
import Synchronization

@testable import VeyrandiIntegrations

final class NotificationReadCallbackFixture: Sendable {
    private struct State {
        var callback: (@Sendable (Int) -> Void)?
        var registrations = 0
    }
    private let state = Mutex(State())
    private let started = AsyncStream<Void>.makeStream()

    var registrations: Int { state.withLock { $0.registrations } }

    func start(_ callback: @escaping @Sendable (Int) -> Void) {
        state.withLock {
            $0.callback = callback; $0.registrations += 1
        }
        started.continuation.yield(())
    }

    func waitForRegistration() async {
        var iterator = started.stream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func complete(_ value: Int) {
        let callback = state.withLock { $0.callback }
        callback?(value)
    }
}

final class NotificationReadBlockingFixture: Sendable {
    private struct State { var ended = false; var released = false }
    private let state = Mutex(State())
    private let releaseSignal = DispatchSemaphore(value: 0)
    private let began = AsyncStream<Void>.makeStream()
    private let ended = AsyncStream<Void>.makeStream()

    var isBlocked: Bool { state.withLock { !$0.ended } }

    func start(_ reply: @escaping @Sendable (Int) -> Void) {
        began.continuation.yield(())
        releaseSignal.wait()
        state.withLock { $0.ended = true }
        ended.continuation.yield(())
        reply(7)
    }

    func waitForStart() async { for await _ in began.stream { break } }
    func waitForEnd() async { for await _ in ended.stream { break } }

    func release() {
        let first = state.withLock { state in
            guard !state.released else { return false }
            state.released = true; return true
        }
        if first { releaseSignal.signal() }
    }
}
