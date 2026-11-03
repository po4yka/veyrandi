import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// The file where the Wallet intent leaves payments until the app moves them into the open book. An isolated test
/// namespace has its own file.
enum NativeWalletInboxLocation {
    static func inbox(namespace: UUID?) -> NativeWalletInbox? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let name = namespace.map { "wallet-inbox-\($0.uuidString).json" } ?? "wallet-inbox.json"
        return NativeWalletInbox(url: base.appending(path: "Purchases").appending(path: name))
    }

    /// The space of the book that is open, so a payment that arrives later goes to that book.
    static func setActiveSpace(_ spaceID: UUID, namespace: UUID?) {
        UserDefaults.standard.set(spaceID.uuidString, forKey: key(namespace: namespace))
    }

    static func activeSpace(namespace: UUID?) -> UUID? {
        UserDefaults.standard.string(forKey: key(namespace: namespace)).flatMap(UUID.init(uuidString:))
    }

    private static func key(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).wallet-active-space" } ?? "native.wallet-active-space"
    }
}

/// Opens the purchase session of the selected book: the Wallet inbox, the reminders, and the first load.
enum NativePurchaseComposition {
    @MainActor
    static func session(
        _ store: SwiftDataPurchaseDecisionStore, in selected: NativeStoreConfiguration, locale: Locale,
        isExample: Bool
    ) async -> NativePurchaseSession {
        let namespace = selected.isolatedNamespace
        let spaceID = selected.activeSpaceID.rawValue
        NativeWalletInboxLocation.setActiveSpace(spaceID, namespace: namespace)
        let session = NativePurchaseSession(
            store: store, inbox: NativeWalletInboxLocation.inbox(namespace: namespace), spaceID: spaceID,
            reminders: isExample ? nil : UserNotificationsPurchaseReminderCenter(locale: locale))
        await session.load()
        await session.receiveWalletPayments()
        return session
    }
}
