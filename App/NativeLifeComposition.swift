import Foundation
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
}
