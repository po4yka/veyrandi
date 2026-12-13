public import Foundation
public import VeyrandiCore

public enum NativeAgentLevel: Int, Hashable, Sendable, Comparable {
    case read, propose, edit

    public static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}

public struct NativeAgentWritePolicy: Sendable {
    public enum Decision: Hashable, Sendable {
        case forbidden
        case rateLimited(seconds: Int)
        case propose
        case commit
    }

    public static let entityLimit = 500
    public static let waitingLimit = 50
    public static let writesPerMinute = 60
    private static let reviewLimit = 20
    private static let hourlyLimit = 100

    private let wait: Int?
    private let hourlyEntities: Int

    public init(grant: UUID, ledger: LedgerBook, proposals: [UUID: Date], at instant: Date) {
        var recent = proposals.filter { instant.timeIntervalSince($0.value) < 60 }
        var unreviewed = 0
        for record in ledger.execution.journalRows where record.command.agentReceipt?.grantID == grant {
            let operation = record.command.identity.operationID
            let created = record.result.metadata.createdAt
            let age = instant.timeIntervalSince(created)
            if age < 60 { recent[operation] = created }
            if age < 3_600, proposals[operation] == nil {
                unreviewed += Self.affected(record.result)
            }
        }
        hourlyEntities = unreviewed
        if recent.count >= Self.writesPerMinute, let oldest = recent.values.min() {
            wait = max(1, Int((60 - instant.timeIntervalSince(oldest)).rounded(.up)))
        } else {
            wait = nil
        }
    }

    public static func affected(_ result: CommandResult) -> Int {
        guard case .committed(let entities) = result.outcome else { return 0 }
        return entities.count
    }

    public func decision(for level: NativeAgentLevel, entities: Int) -> Decision {
        guard level != .read else { return .forbidden }
        if let wait { return .rateLimited(seconds: wait) }
        guard level == .edit, entities <= Self.reviewLimit, hourlyEntities <= Self.hourlyLimit - entities else {
            return .propose
        }
        return .commit
    }
}
