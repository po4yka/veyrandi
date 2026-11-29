public import VeyrandiCore

extension NativeAttachmentStore {
    public func attachmentsIfReadable(for owner: NativeAttachmentOwner) async -> [NativeAttachment]? {
        do { return try await attachments(for: owner) } catch { return nil }
    }

    @discardableResult
    public func removeOrKeepOrphan(_ id: EntityID<Attachment>) async -> Bool {
        do {
            try await remove(id)
            return true
        } catch {
            return false
        }
    }
}
