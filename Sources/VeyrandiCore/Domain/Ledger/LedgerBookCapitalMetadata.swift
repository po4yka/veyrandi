extension LedgerBook {
    func capitalMetadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .asset(let ref): capital.assets.first { $0.asset.id == ref.id }?.asset.metadata
        case .assetPosition(let ref): capital.holdings.first { $0.position.id == ref.id }?.position.metadata
        case .debt(let ref): capital.debts.first { $0.debt.id == ref.id }?.debt.metadata
        case .noncashPosition(let ref): capital.noncash.first { $0.id == ref.id }?.metadata
        case .capitalSnapshot(let ref): capital.snapshots.first { $0.id == ref.id }?.metadata
        default: nil
        }
    }
}
