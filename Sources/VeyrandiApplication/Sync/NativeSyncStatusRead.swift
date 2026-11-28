extension NativeSyncEngine {
    public func statusIfReadable() async -> NativeSyncStatus? {
        do { return try await status() } catch { return nil }
    }
}
