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

final class NotificationReadDeadlineFixture: Sendable {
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
    var deadline: NativeNotificationReadDeadline {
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

    /// Delivers even after cancellation to model a timer callback already in flight.
    func expire() {
        let callback = state.withLock { $0.callback }
        callback?()
    }
}

/// A bounded synchronous SDK registrar fixture. The test always releases it in defer.
final class NotificationReadBlockingFixture: Sendable {
    private struct State { var ended = false; var safetyExpired = false; var released = false }
    private let state = Mutex(State())
    private let releaseSignal = DispatchSemaphore(value: 0)
    private let began = AsyncStream<Void>.makeStream()
    private let ended = AsyncStream<Void>.makeStream()

    var isBlocked: Bool { state.withLock { !$0.ended } }
    var safetyExpired: Bool { state.withLock { $0.safetyExpired } }

    func start(_ reply: @escaping @Sendable (Int) -> Void) {
        began.continuation.yield(())
        let expired = releaseSignal.wait(timeout: .now() + .seconds(5)) == .timedOut
        state.withLock {
            $0.ended = true; $0.safetyExpired = expired
        }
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
