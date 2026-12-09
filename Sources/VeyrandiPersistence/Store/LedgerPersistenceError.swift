public enum LedgerPersistenceError: Error, Hashable, Sendable {
    case readOnly
    case invalidArchive
}

public enum LedgerCommitStage: Hashable, Sendable {
    case beforeSave
    case afterSaveBeforeAcknowledgement
}
