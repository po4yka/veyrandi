import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// Opens the purchase access of a mount. The release catalog is empty until the product decisions exist.
enum NativeAccessComposition {
    @MainActor
    static func session(owner: EntityID<LocalIdentity>) -> NativeAccessSession {
        #if DEBUG
            if let fixture = NativeAccessTestComposition.session(owner: owner) { return fixture }
        #endif
        return NativeAccessSession(store: StoreKitAccessStore(), catalog: .release, owner: owner)
    }
}
