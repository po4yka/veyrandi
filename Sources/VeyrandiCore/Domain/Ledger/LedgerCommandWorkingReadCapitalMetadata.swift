extension LedgerCommandWorkingRead {
    func capitalMetadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .asset(let ref): assets.first { $0.asset.id == ref.id }?.asset.metadata
        case .assetPosition(let ref): holdings.first { $0.position.id == ref.id }?.position.metadata
        case .debt(let ref): debts.first { $0.debt.id == ref.id }?.debt.metadata
        case .noncashPosition(let ref): noncash.first { $0.id == ref.id }?.metadata
        case .capitalSnapshot(let ref): snapshots.first { $0.id == ref.id }?.metadata
        default: nil
        }
    }
}
