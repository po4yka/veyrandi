import Observation

@MainActor
func until(_ condition: @escaping @MainActor @Sendable () -> Bool) async {
    while !Task.isCancelled {
        let (changed, continuation) = AsyncStream<Void>.makeStream()
        if withObservationTracking(condition, onChange: { continuation.finish() }) { return }
        for await _ in changed {}
    }
}
