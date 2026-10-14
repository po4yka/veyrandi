public import Foundation
public import VeyrandiCore

/// The host app's scoped durable write seam. A returned application has already been saved.
public protocol LedgerRepository: Sendable {
    func read(spaceID: SpaceID) async throws -> FinancialEngineRead
    func commit(_ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date) async throws
        -> LedgerCommitAcceptance
}

/// The adapter publishes the financial result and trusted calculation read from one atomic snapshot.
public struct LedgerCommitAcceptance: Hashable, Sendable {
    public let application: LedgerCommandApplication
    public let read: FinancialEngineRead

    public init(application: LedgerCommandApplication, read: FinancialEngineRead) throws {
        guard application.book == read.ledger else { throw DomainValidationError.conflict }
        self.application = application; self.read = read
    }
}
