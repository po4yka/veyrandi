public import Foundation
public import VeyrandiCore

extension NativeSharingService {
    public func overviewIfReadable(spaceID: SpaceID, at instant: Date) async -> NativeSharingOverview? {
        do { return try await overview(spaceID: spaceID, at: instant) } catch { return nil }
    }

    @discardableResult
    public func acknowledgeChangeIfPossible(spaceID: SpaceID) -> Bool {
        do {
            try acknowledgeChange(spaceID: spaceID)
            return true
        } catch {
            return false
        }
    }
}
