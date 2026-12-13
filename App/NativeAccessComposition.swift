import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

enum NativeAccessComposition {
    @MainActor
    static func session(owner: EntityID<LocalIdentity>) -> NativeAccessSession {
        #if DEBUG
            if let fixture = NativeAccessTestComposition.session(owner: owner) { return fixture }
        #endif
        return NativeAccessSession(store: StoreKitAccessStore(), catalog: .release, owner: owner, now: Date.init)
    }
}
