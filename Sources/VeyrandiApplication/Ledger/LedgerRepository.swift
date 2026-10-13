public import Foundation
public import VeyrandiCore

/// The host app's scoped durable write seam. A returned application has already been saved.
public protocol LedgerRepository: Sendable {
    func read(spaceID: SpaceID) async throws -> LedgerBook
    func commit(_ command: LedgerCommand, expectedGeneration: Revision, at instant: Date) async throws
        -> LedgerCommandApplication
}
