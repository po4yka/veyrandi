public import Foundation
public import VeyrandiCore

/// Retained review data is not execution authority. The host must check the current trusted basis before dispatch.
public struct NativeReviewedLedgerCommand: Hashable, Sendable {
    public let command: LedgerCommand
    public let basis: CalculationReadBasis
    public let units: [AccountUnit]
    public let preparedAt: Date
    public var operationID: UUID { command.identity.operationID }

    public init(command: LedgerCommand, source: FinancialEngineRead, preparedAt: Date) throws {
        _ = try source.ledger.applying(command, at: preparedAt)
        var units = Dictionary(uniqueKeysWithValues: source.ledger.units.map { ($0.id, $0) })
        for operation in command.operations {
            if case .unit(let value) = operation { units[value.id] = value }
        }
        try self.init(command: command, basis: source.basis, units: Array(units.values), preparedAt: preparedAt)
    }

    /// The current-format codec uses this structural initializer; importing the value never dispatches it.
    public init(command: LedgerCommand, basis: CalculationReadBasis, units: [AccountUnit], preparedAt: Date) throws {
        guard preparedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("review instant")
        }
        guard units.count <= 8192, Set(units.map(\.id)).count == units.count else {
            throw DomainValidationError.invalidValue("review unit context")
        }
        for unit in units { try unit.metadata.require(spaceID: basis.spaceID) }
        for expected in command.identity.expectedRevisions {
            guard expected.target.spaceID == basis.spaceID else { throw DomainValidationError.scopeMismatch }
        }
        for operation in command.operations { try Self.requireScope(operation, basis: basis) }
        self.command = command
        self.basis = basis
        self.units = units.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        self.preparedAt = preparedAt
    }

    public func hasAcceptedReceipt(in read: FinancialEngineRead) -> Bool {
        read.basis.spaceID == basis.spaceID && read.basis.storeID == basis.storeID
            && read.basis.principal == basis.principal
            && read.ledger.journal.contains { $0.command == command }
    }

    // The closed review representation checks each command operation without granting write permission.
    // swiftlint:disable:next cyclomatic_complexity
    private static func requireScope(_ operation: LedgerCommandOperation, basis: CalculationReadBasis) throws {
        switch operation {
        case .reviewedInvestmentOpening(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedInvestmentTrade(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedInvestmentReversal(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedInvestmentAction(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedInvestmentActionReversal(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedDebtSettlement(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedDebtSettlementChange(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .investmentAsset(let value): try value.asset.metadata.require(spaceID: basis.spaceID)
        case .noncashPosition(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .capitalSnapshot(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .investmentHolding(let value): try value.position.metadata.require(spaceID: basis.spaceID)
        case .debt(let value): try value.debt.metadata.require(spaceID: basis.spaceID)
        case .account(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .unit(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .opening(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .event(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .category(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .tag(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .place(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .rule(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .template(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .reorderCategories, .reorderAccounts: break
        case .counterparty(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .reviewedSubscription(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .budget(let value): try value.budget.metadata.require(spaceID: basis.spaceID)
        case .fundingTarget(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .goal(let value): try value.metadata.require(spaceID: basis.spaceID)
        case .repeatingPayment(let value): try value.payment.metadata.require(spaceID: basis.spaceID)
        case .receivedCashAssignment(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedFundingUse(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedPlanFundingUse(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedFundingProposal(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedFundingMove(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .reviewedGoalRelease(let value):
            guard value.basis == basis else { throw DomainValidationError.conflict }
        case .trashEvents, .restore: break
        }
    }
}

public protocol NativeLedgerCommandReviewStore: Sendable {
    func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand]
    func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand?
    func retain(_ review: NativeReviewedLedgerCommand) async throws
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws
}
