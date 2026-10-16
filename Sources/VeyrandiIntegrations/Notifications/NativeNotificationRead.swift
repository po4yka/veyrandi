import Dispatch
import Synchronization

enum NativeNotificationReadError: Error, Equatable {
    case timedOut
}

struct NativeNotificationReadDeadline: Sendable {
    let schedule: @Sendable (@escaping @Sendable () -> Void) -> @Sendable () -> Void

    static let standard = Self.after(.seconds(5))

    static func after(_ interval: Duration) -> Self {
        Self { timeout in
            let task = Task { @concurrent in
                do { try await Task.sleep(for: interval) } catch { return }
                timeout()
            }
            return { task.cancel() }
        }
    }
}

enum NativeNotificationRead {
    private static let registrations = DispatchQueue(
        label: "dev.po4yka.veyrandi.notification-reads", qos: .userInitiated)

    static func value<Value: Sendable>(
        deadline: NativeNotificationReadDeadline = .standard,
        start: @escaping @Sendable (@escaping @Sendable (Value) -> Void) -> Void
    ) async throws -> Value {
        try Task.checkCancellation()
        let wait = NativeNotificationReadWait<Value>()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard wait.install(continuation) else { return }
                let cancelDeadline = deadline.schedule { [weak wait] in
                    wait?.finish(.failure(NativeNotificationReadError.timedOut))
                }
                wait.installDeadline(cancelDeadline)
                registrations.async { [weak wait] in
                    guard wait?.claimRegistration() == true else { return }
                    start { [weak wait] value in wait?.finish(.success(value)) }
                }
            }
        } onCancel: {
            wait.finish(.failure(CancellationError()))
        }
    }
}

/// Only state transitions hold the mutex. SDK registration, timer cancellation and resumption do not.
private final class NativeNotificationReadWait<Value: Sendable>: Sendable {
    private enum Phase {
        case ready
        case waiting(CheckedContinuation<Value, any Error>)
        case finishedBeforeInstall(Result<Value, any Error>)
        case finished
    }
    private struct State {
        var phase = Phase.ready
        var cancelDeadline: (@Sendable () -> Void)?
        var registrationClaimed = false
    }
    private let state = Mutex(State())

    func install(_ continuation: CheckedContinuation<Value, any Error>) -> Bool {
        let outcome: (Bool, Result<Value, any Error>?) = state.withLock { state in
            switch state.phase {
            case .ready:
                state.phase = .waiting(continuation)
                return (true, nil)
            case .finishedBeforeInstall(let result):
                state.phase = .finished
                return (false, result)
            case .waiting, .finished:
                preconditionFailure("Notification read continuation was installed twice")
            }
        }
        if let result = outcome.1 { continuation.resume(with: result) }
        return outcome.0
    }

    func installDeadline(_ cancel: @escaping @Sendable () -> Void) {
        let stored = state.withLock { state in
            guard case .waiting = state.phase else { return false }
            state.cancelDeadline = cancel
            return true
        }
        if !stored { cancel() }
    }

    /// This claim is the registration boundary; expiration while queued cannot start a later read.
    func claimRegistration() -> Bool {
        state.withLock { state in
            guard case .waiting = state.phase, !state.registrationClaimed else { return false }
            state.registrationClaimed = true
            return true
        }
    }

    func finish(_ result: Result<Value, any Error>) {
        let completion: (CheckedContinuation<Value, any Error>?, (@Sendable () -> Void)?) = state.withLock { state in
            switch state.phase {
            case .ready:
                state.phase = .finishedBeforeInstall(result)
                return (nil, nil)
            case .waiting(let continuation):
                state.phase = .finished
                let cancel = state.cancelDeadline
                state.cancelDeadline = nil
                return (continuation, cancel)
            case .finishedBeforeInstall, .finished:
                return (nil, nil)
            }
        }
        completion.1?()
        completion.0?.resume(with: result)
    }
}
