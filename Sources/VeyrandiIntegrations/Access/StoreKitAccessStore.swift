public import Foundation
import StoreKit
public import VeyrandiApplication

/// StoreKit 2 behind the access boundary. It finishes only a verified transaction and sends no purchase data anywhere.
public struct StoreKitAccessStore: NativeAccessStore {
    public init() {}

    public func offers(productIDs: [String]) async throws -> [NativeAccessOffer] {
        var offers: [NativeAccessOffer] = []
        for product in try await Product.products(for: productIDs) where Self.mayGrant(product.type) {
            offers.append(await Self.offer(product))
        }
        return offers
    }

    public func transactions(productIDs: [String]) async throws -> [NativeAccessTransaction] {
        var results: [UInt64: VerificationResult<Transaction>] = [:]
        for productID in productIDs {
            if let latest = await Transaction.latest(for: productID) {
                results[latest.unsafePayloadValue.id] = latest
            }
            for await current in Transaction.currentEntitlements(for: productID) {
                results[current.unsafePayloadValue.id] = current
            }
        }
        var transactions: [NativeAccessTransaction] = []
        for result in results.values
        where !result.unsafePayloadValue.isUpgraded && Self.mayGrant(result.unsafePayloadValue.productType) {
            transactions.append(await Self.transaction(result))
        }
        return transactions
    }

    public func purchase(productID: String) async throws -> NativeAccessPurchaseOutcome {
        guard let product = try await Product.products(for: [productID]).first else {
            throw StoreKitError.notAvailableInStorefront
        }
        switch try await product.purchase() {
        case .success(let result):
            if case .verified(let transaction) = result { await transaction.finish() }
            return .completed(await Self.transaction(result))
        case .pending: return .pending
        case .userCancelled: return .cancelled
        @unknown default: return .pending
        }
    }

    public func restore() async throws {
        try await AppStore.sync()
    }

    public func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let listener = Task {
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listener.cancel() }
        }
    }

    /// The Store gives no end date for a non-renewing product and a consumable is not a right. Neither may look like a
    /// lifetime right, so they stay out until the product decisions state their terms.
    private static func mayGrant(_ type: Product.ProductType) -> Bool {
        type == .autoRenewable || type == .nonConsumable
    }

    private static func offer(_ product: Product) async -> NativeAccessOffer {
        let trial = await trial(of: product)
        return NativeAccessOffer(
            id: product.id, name: product.displayName, displayPrice: product.displayPrice,
            period: product.subscription.map { period($0.subscriptionPeriod, style: product) },
            renews: product.type == .autoRenewable, trial: trial, isFamilyShareable: product.isFamilyShareable)
    }

    /// A returning subscriber is not eligible and pays at once, so the Store's offer alone does not promise a trial.
    private static func trial(of product: Product) async -> String? {
        guard let subscription = product.subscription, let offer = subscription.introductoryOffer,
            offer.paymentMode == .freeTrial, await subscription.isEligibleForIntroOffer
        else { return nil }
        return period(offer.period, style: product)
    }

    private static func period(_ period: Product.SubscriptionPeriod, style product: Product) -> String {
        period.formatted(product.subscriptionPeriodFormatStyle)
    }

    /// The unsafe payload only names the product and dates of an unverified transaction. The verification result stays
    /// on the value, and the evaluation grants nothing from it.
    private static func transaction(_ result: VerificationResult<Transaction>) async -> NativeAccessTransaction {
        let transaction = result.unsafePayloadValue
        let verification: NativeAccessTransaction.Verification
        switch result {
        case .verified: verification = .verified
        case .unverified: verification = .unverified
        }
        return NativeAccessTransaction(
            productID: transaction.productID, verification: verification,
            ownership: transaction.ownershipType == .familyShared ? .familyShared : .purchased,
            purchasedAt: transaction.purchaseDate, expiresAt: transaction.expirationDate,
            revokedAt: transaction.revocationDate, renewal: await renewal(of: transaction))
    }

    private static func renewal(of transaction: Transaction) async -> NativeAccessTransaction.Renewal? {
        guard transaction.productType == .autoRenewable else { return nil }
        guard let status = await transaction.subscriptionStatus else { return .subscribed }
        // The status belongs to the subscription group. For another product of the group it says nothing about this
        // one, so the dates of this transaction decide.
        guard status.transaction.unsafePayloadValue.productID == transaction.productID else { return .subscribed }
        switch status.state {
        case .subscribed: return .subscribed
        case .inGracePeriod:
            // An unverified renewal record gives no end, so the evaluation grants nothing past the paid period.
            if case .verified(let info) = status.renewalInfo {
                return .gracePeriod(until: info.gracePeriodExpirationDate)
            }
            return .gracePeriod(until: nil)
        case .inBillingRetryPeriod: return .billingRetry
        case .expired: return .expired
        case .revoked: return .revoked
        default: return .expired
        }
    }
}
