import Synchronization
import Testing

@testable import VeyrandiIntegrations

@Suite(.timeLimit(.minutes(1)))
struct NativeNotificationReadTests {
    @Test func timeoutWinsBeforeLateOSCallback() async {
        let callback = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let task = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: callback.start) }
        await callback.waitForRegistration()
        clock.expire()
        callback.complete(7)
        await #expect(throws: NativeNotificationReadError.timedOut) { try await task.value }
        #expect(!clock.active)
    }

    @Test func immediateCallbackReleasesDeadline() async throws {
        let clock = IntegrationDeadlineFixture()
        let value: Int = try await NativeNotificationRead.value(deadline: clock.deadline) { $0(7) }
        #expect(value == 7)
        #expect(!clock.active)
        clock.expire()
    }

    @Test func callbackBeforeDeadlineAndDuplicateCallbackKeepFirstValue() async throws {
        let callback = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let task = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: callback.start) }
        await callback.waitForRegistration()
        callback.complete(7)
        clock.expire()
        callback.complete(8)
        #expect(try await task.value == 7)
        #expect(!clock.active)
    }

    @Test func cancellationBeforeEntryDoesNotRegisterRead() async {
        let callback = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let entry = AsyncStream<Void>.makeStream()
        let task = Task {
            for await _ in entry.stream { break }
            return try await NativeNotificationRead.value(deadline: clock.deadline) { reply in
                callback.start(reply); reply(7)
            }
        }
        task.cancel(); entry.continuation.yield(())
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(callback.registrations == 0)
        #expect(!clock.active)
    }

    @Test func cancellationAfterRegistrationWinsBeforeLateCallback() async {
        let callback = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let task = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: callback.start) }
        await callback.waitForRegistration()
        task.cancel()
        callback.complete(7)
        clock.expire()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(!clock.active)
    }

    @Test func cancellationDuringDeadlineInstallationDoesNotRegisterRead() async {
        let callback = NotificationReadCallbackFixture()
        let box = Mutex<Task<Int, any Error>?>(nil)
        let clock = IntegrationDeadlineFixture { box.withLock { $0 }?.cancel() }
        let entry = AsyncStream<Void>.makeStream()
        let task = Task {
            for await _ in entry.stream { break }
            return try await NativeNotificationRead.value(deadline: clock.deadline) { reply in
                callback.start(reply); reply(7)
            }
        }
        box.withLock { $0 = task }; entry.continuation.yield(())
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(callback.registrations == 0)
        #expect(!clock.active)
    }

    @Test func cancellationDuringReadRegistrationIgnoresItsCallback() async {
        let clock = IntegrationDeadlineFixture(), box = Mutex<Task<Int, any Error>?>(nil)
        let entry = AsyncStream<Void>.makeStream()
        let task = Task {
            for await _ in entry.stream { break }
            return try await NativeNotificationRead.value(deadline: clock.deadline) { reply in
                box.withLock { $0 }?.cancel(); reply(7)
            }
        }
        box.withLock { $0 = task }; entry.continuation.yield(())
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(!clock.active)
    }

    @Test(arguments: [true, false])
    func timeoutAndCancellationKeepFirstTerminalEvent(timeoutFirst: Bool) async {
        let callback = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let task = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: callback.start) }
        await callback.waitForRegistration()
        if timeoutFirst { clock.expire(); task.cancel() } else { task.cancel(); clock.expire() }
        callback.complete(7)
        if timeoutFirst {
            await #expect(throws: NativeNotificationReadError.timedOut) { try await task.value }
        } else {
            await #expect(throws: CancellationError.self) { try await task.value }
        }
        #expect(!clock.active)
    }

    @Test func actualDeadlineReturnsBeforeAControlledLateCallback() async {
        let callback = NotificationReadCallbackFixture()
        let deadline = IntegrationDeadline.after(.zero)
        await #expect(throws: NativeNotificationReadError.timedOut) {
            let value: Int = try await NativeNotificationRead.value(deadline: deadline, start: callback.start)
            return value
        }
        callback.complete(7)
    }
    @Test(arguments: [true, false])
    func blockedRegistrationCannotHoldTheCallerOrStartExpiredQueuedReads(timeoutFirst: Bool) async throws {
        let block = NotificationReadBlockingFixture(), clock = IntegrationDeadlineFixture()
        defer { block.release() }
        try await withTaskCancellationHandler {
            let first = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: block.start) }
            await block.waitForStart()
            if timeoutFirst { clock.expire() } else { first.cancel() }
            if timeoutFirst {
                await #expect(throws: NativeNotificationReadError.timedOut) { try await first.valueOrCancel }
            } else {
                await #expect(throws: CancellationError.self) { try await first.valueOrCancel }
            }
            #expect(block.isBlocked, "The app must return while the synchronous registrar is still blocked")
            #expect(clock.cancellations == 1)
            let queued = NotificationReadCallbackFixture(), queuedClock = IntegrationDeadlineFixture()
            let second = Task {
                try await NativeNotificationRead.value(deadline: queuedClock.deadline, start: queued.start)
            }
            await queuedClock.waitForSchedule()
            queuedClock.expire()
            await #expect(throws: NativeNotificationReadError.timedOut) { try await second.valueOrCancel }
            #expect(block.isBlocked)
            block.release()
            await block.waitForEnd()
            let barrier: Int = try await NativeNotificationRead.value(deadline: IntegrationDeadlineFixture().deadline) {
                $0(9)
            }
            #expect(barrier == 9)
            #expect(queued.registrations == 0, "An expired queued read must not start after the queue is released")
            #expect(queuedClock.cancellations == 1)
        } onCancel: {
            block.release()
        }
    }

    @Test func aLateCallbackCannotCompleteTheNextRead() async throws {
        let old = NotificationReadCallbackFixture(), clock = IntegrationDeadlineFixture()
        let first = Task { try await NativeNotificationRead.value(deadline: clock.deadline, start: old.start) }
        await old.waitForRegistration()
        clock.expire()
        await #expect(throws: NativeNotificationReadError.timedOut) { try await first.valueOrCancel }
        let current = NotificationReadCallbackFixture(), currentClock = IntegrationDeadlineFixture()
        let second = Task {
            try await NativeNotificationRead.value(deadline: currentClock.deadline, start: current.start)
        }
        await current.waitForRegistration()
        old.complete(99)
        current.complete(7)
        #expect(try await second.value == 7)
        #expect(clock.cancellations == 1)
        #expect(currentClock.cancellations == 1)
    }

}
