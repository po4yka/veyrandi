public enum LedgerPersistenceError: Error, Hashable, Sendable {
    case readOnly
    case invalidArchive
}

/// An injected observer can fail before save or interrupt acknowledgement after a real save.
public enum LedgerCommitStage: Hashable, Sendable {
    case beforeSave
    case afterSaveBeforeAcknowledgement
}
