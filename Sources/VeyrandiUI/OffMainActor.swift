@concurrent func offMainActor<Value: Sendable, Failure: Error>(
    _ work: @Sendable () throws(Failure) -> Value
) async throws(Failure) -> Value {
    try work()
}
