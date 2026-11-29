public import Foundation

extension NativeAIService {
    public func storedHandlesIfReadable(_ provider: NativeAIProvider) async -> Set<UUID>? {
        do { return try await storedHandles(provider) } catch { return nil }
    }

    @discardableResult
    public func removeKeyOrKeepOrphan(_ provider: NativeAIProvider, handle: UUID) async -> Bool {
        do {
            try await removeKey(provider, handle: handle)
            return true
        } catch {
            return false
        }
    }
}
