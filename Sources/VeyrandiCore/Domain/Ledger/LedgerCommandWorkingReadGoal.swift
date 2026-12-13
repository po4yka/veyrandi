import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateFundingTarget(_ value: FundingTarget, at instant: Date) throws {
        let old = targets.first { $0.id == value.id }
        let updated = try FundingTarget(
            id: value.id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant),
            name: value.name, definition: value.definition)
        targets.upsert(updated, id: \.id)
    }

    mutating func updateGoal(_ value: SavingsGoal, at instant: Date) throws {
        let old = goals.first { $0.id == value.id }
        let updated = try SavingsGoal(
            id: value.id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant),
            target: value.target, account: value.account, image: value.image)
        goals.upsert(updated, id: \.id)
    }
}
