#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic Store states for the installed-app test of the page. The real StoreKit calls have their own tests
    /// against the local configuration file.
    enum NativeAccessTestComposition {
        private static let products = ["active", "grace", "family", "expired", "refunded", "unverified"]

        @MainActor
        static func session(owner: EntityID<LocalIdentity>) -> NativeAccessSession? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-native-test-access-fixture"),
                arguments.indices.contains(index + 1), arguments[index + 1] == "1",
                // Only with the isolated test store: a personal store never gets a Store fixture.
                (try? NativeStoreConfiguration.current())?.isolatedNamespace != nil
            else { return nil }
            return NativeAccessSession(
                store: NativeAccessFixtureStore(), catalog: .init(productIDs: products.map { "test.\($0)" }),
                owner: owner)
        }
    }

    private struct NativeAccessFixtureStore: NativeAccessStore {
        func offers(productIDs: [String]) async throws -> [NativeAccessOffer] {
            productIDs.map {
                NativeAccessOffer(
                    id: $0, name: "Test \($0.dropFirst(5))", displayPrice: "$2.99", period: "1 month", renews: true,
                    trial: "1 week", isFamilyShareable: true)
            }
        }

        func transactions(productIDs: [String]) async throws -> [NativeAccessTransaction] {
            let now = Date()
            let (past, future) = (now.addingTimeInterval(-86_400), now.addingTimeInterval(86_400))
            let bought = now.addingTimeInterval(-86_400 * 40)
            func make(
                _ name: String, expiresAt: Date, revokedAt: Date? = nil, renewal: NativeAccessTransaction.Renewal
            ) -> NativeAccessTransaction {
                NativeAccessTransaction(
                    productID: "test.\(name)", verification: name == "unverified" ? .unverified : .verified,
                    ownership: name == "family" ? .familyShared : .purchased, purchasedAt: bought,
                    expiresAt: expiresAt, revokedAt: revokedAt, renewal: renewal)
            }
            return [
                make("active", expiresAt: future, renewal: .subscribed),
                make("grace", expiresAt: past, renewal: .gracePeriod(until: future)),
                make("family", expiresAt: future, renewal: .subscribed),
                make("expired", expiresAt: past, renewal: .expired),
                make("refunded", expiresAt: future, revokedAt: past, renewal: .revoked),
                make("unverified", expiresAt: future, renewal: .subscribed),
            ]
        }

        func purchase(productID: String) async throws -> NativeAccessPurchaseOutcome { .pending }
        func restore() async throws {}
        func changes() -> AsyncStream<Void> { AsyncStream { _ in } }
    }
#endif
