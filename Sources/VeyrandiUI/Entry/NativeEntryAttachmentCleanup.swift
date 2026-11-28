import VeyrandiApplication
import VeyrandiCore

enum NativeEntryAttachmentCleanup {
    static func removeAll(of event: EntityID<LedgerEvent>, from store: any NativeAttachmentStore) async {
        let items: [NativeAttachment]
        do {
            items = try await store.attachments(for: .event(event))
        } catch {
            NativeFailureLog.record("entry attachment cleanup read", error)
            return
        }
        for item in items {
            do {
                try await store.remove(item.id)
            } catch {
                NativeFailureLog.record("entry attachment cleanup remove", error)
            }
        }
    }
}
