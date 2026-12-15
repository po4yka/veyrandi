struct IntegrationDeadline: Sendable {
    let schedule: @Sendable (@escaping @Sendable () -> Void) -> @Sendable () -> Void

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
