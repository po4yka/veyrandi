import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

enum NativeLifeComposition {
    @MainActor
    static func session(
        _ store: SwiftDataLifeBookStore, locale: Locale, isExample: Bool
    ) async -> NativeLifeSession {
        let session = NativeLifeSession(
            store: store, reminders: isExample ? nil : UserNotificationsWarrantyReminderCenter(locale: locale))
        await session.load()
        return session
    }

    @MainActor
    static func own(
        _ book: NativeLocalBook, in books: [NativeLocalBook], active: NativeLifeSession?, root: URL
    ) async -> NativeLifeSession? {
        func isPersonal(_ book: NativeLocalBook) -> Bool {
            if case .current = book.location { true } else { false }
        }
        if isPersonal(book) { return active }
        guard let personal = books.first(where: isPersonal) else { return nil }
        do {
            let store = try SwiftDataLifeBookStore(
                storeURL: personal.storeURL(.life, in: root), spaceID: personal.spaceID, storageAllowsSave: false)
            let session = NativeLifeSession(store: store)
            await session.load()
            return session
        } catch {
            NativeStoreLog.failure("store own life", error)
            return nil
        }
    }
}
