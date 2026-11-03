import Foundation
import VeyrandiApplication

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
}
