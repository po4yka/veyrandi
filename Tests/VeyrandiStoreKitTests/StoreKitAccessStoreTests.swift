#if os(iOS)
    import Foundation
    import StoreKit
    import StoreKitTest
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiIntegrations

    /// Runs the real StoreKit 2 calls against the local configuration file. SKTestSession state is process-wide, so the
    /// suite is serialized. No App Store account, network or real purchase takes part.
    @MainActor
    @Suite("StoreKit access store", .serialized)
    final class StoreKitAccessStoreTests {
        private static let monthly = "test.veyrandi.monthly"
        private static let lifetime = "test.veyrandi.lifetime"
        private static let prepaid = "test.veyrandi.prepaid"
        private static let all = [monthly, lifetime, prepaid]

        private let session: SKTestSession
        private let store = StoreKitAccessStore()
        private let owner = EntityID<LocalIdentity>()

        init() async throws {
            let url = try #require(
                Bundle(for: StoreKitAccessStoreTests.self).url(forResource: "VeyrandiLocal", withExtension: "storekit"))
            session = try SKTestSession(contentsOf: url)
            session.resetToDefaultState()
            session.disableDialogs = true
            session.clearTransactions()
            try await session.setSimulatedError(nil, forAPI: .verification)
        }

        private func access(_ productID: String) async throws -> NativeProductAccess? {
            try NativeAccessEvaluation.access(
                await store.transactions(productIDs: [productID]), owner: owner, at: Date()
            ).first
        }

        /// StoreKit applies a local session change asynchronously, so a state check polls with a bound.
        private func eventually(
            _ description: String, sourceLocation: SourceLocation = #_sourceLocation,
            _ condition: () async throws -> Bool
        ) async throws {
            for _ in 0..<100 {
                if try await condition() { return }
                try await Task.sleep(for: .milliseconds(200))
            }
            Issue.record("Timed out: \(description)", sourceLocation: sourceLocation)
        }

        private func completed(_ productID: String) async throws -> NativeAccessTransaction {
            guard case .completed(let transaction) = try await store.purchase(productID: productID) else {
                throw DomainValidationError.invalidState("no completed test purchase")
            }
            return transaction
        }

        private func isUnfinished(_ productID: String) async -> Bool {
            for await result in Transaction.unfinished where result.unsafePayloadValue.productID == productID {
                return true
            }
            return false
        }

        @Test("Offers carry the Store's price, periods, trial and Family Sharing")
        func offers() async throws {
            let offers = try await store.offers(productIDs: Self.all)
            #expect(Set(offers.map(\.id)) == [Self.monthly, Self.lifetime])
            let monthly = try #require(offers.first { $0.id == Self.monthly })
            #expect(monthly.name == "Test monthly")
            #expect(monthly.displayPrice.contains("2.99"))
            #expect(monthly.renews)
            #expect(monthly.period != nil)
            #expect(monthly.trial != nil)
            #expect(monthly.isFamilyShareable)
            let lifetime = try #require(offers.first { $0.id == Self.lifetime })
            #expect(!lifetime.renews)
            #expect(lifetime.period == nil)
            #expect(lifetime.isFamilyShareable)
        }

        @Test("A verified lifetime purchase grants access and finishes the transaction")
        func verifiedPurchase() async throws {
            #expect(try await access(Self.lifetime) == nil)
            let transaction = try await completed(Self.lifetime)
            #expect(transaction.verification == .verified)
            #expect(transaction.ownership == .purchased)
            let access = try #require(try await access(Self.lifetime))
            #expect(access.status == .active(until: nil))
            #expect(access.isGranted(at: Date()))
            #expect(await !isUnfinished(Self.lifetime))
        }

        @Test("A non-renewing product has no Store end date, so it grants nothing")
        func nonRenewingPurchase() async throws {
            _ = try await completed(Self.prepaid)
            #expect(try await access(Self.prepaid) == nil)
        }

        @Test("A transaction that fails verification grants nothing and stays unfinished")
        func unverifiedPurchase() async throws {
            try await session.setSimulatedError(.verification(.invalidSignature), forAPI: .verification)
            let transaction = try await completed(Self.lifetime)
            #expect(transaction.verification == .unverified)
            let access = try #require(try await access(Self.lifetime))
            #expect(access.status == .unverified)
            #expect(access.evidence.state == .observed)
            #expect(!access.isGranted(at: Date()))
            #expect(await isUnfinished(Self.lifetime))
        }

        @Test("A verified subscription is current until the Store expires it")
        func subscriptionExpiry() async throws {
            _ = try await completed(Self.monthly)
            let current = try #require(try await access(Self.monthly))
            #expect(current.isSubscription)
            #expect(current.isGranted(at: Date()))
            try session.expireSubscription(productIdentifier: Self.monthly)
            try await eventually("the subscription expires") {
                try await self.access(Self.monthly)?.isGranted(at: Date()) == false
            }
            let expired = try #require(try await access(Self.monthly))
            guard case .expired = expired.status else {
                Issue.record("Expected expired, got \(expired.status)")
                return
            }
        }

        @Test("A billing failure with a grace period keeps access until the grace period ends")
        func grace() async throws {
            session.shouldEnterBillingRetryOnRenewal = true
            session.billingGracePeriodIsEnabled = true
            _ = try await completed(Self.monthly)
            try session.forceRenewalOfSubscription(productIdentifier: Self.monthly)
            try await eventually("the subscription enters its grace period") {
                guard case .grace = try await self.access(Self.monthly)?.status else { return false }
                return true
            }
            #expect(try #require(try await access(Self.monthly)).isGranted(at: Date()))
        }

        @Test("A billing failure without a grace period removes access")
        func billingRetry() async throws {
            session.shouldEnterBillingRetryOnRenewal = true
            session.billingGracePeriodIsEnabled = false
            _ = try await completed(Self.monthly)
            try session.forceRenewalOfSubscription(productIdentifier: Self.monthly)
            try await eventually("the subscription enters billing retry") {
                try await self.access(Self.monthly)?.status == .billingRetry
            }
            #expect(try #require(try await access(Self.monthly)).isGranted(at: Date()) == false)
            let renewal = try await store.transactions(productIDs: [Self.monthly]).first?.renewal
            #expect(renewal == .billingRetry)
        }

        @Test("A returning subscriber is offered no trial")
        func trialEligibility() async throws {
            _ = try await completed(Self.monthly)
            try await eventually("the trial is no longer offered") {
                try await self.store.offers(productIDs: [Self.monthly]).first?.trial == nil
            }
        }

        @Test("A refund removes access from a one-time purchase")
        func refund() async throws {
            _ = try await completed(Self.lifetime)
            let identifier = try #require(session.allTransactions().first?.identifier)
            try session.refundTransaction(identifier: identifier)
            try await eventually("the purchase is refunded") {
                guard case .refunded = try await self.access(Self.lifetime)?.status else { return false }
                return true
            }
            #expect(try #require(try await access(Self.lifetime)).evidence.state == .revoked)
        }

        @Test("Restore synchronizes with the Store and keeps the verified right")
        func restore() async throws {
            _ = try await completed(Self.lifetime)
            try await store.restore()
            #expect(try #require(try await access(Self.lifetime)).isGranted(at: Date()))
        }

        @Test("A failed restore reports the failure and changes no right")
        func restoreFailure() async throws {
            _ = try await completed(Self.lifetime)
            try await session.setSimulatedError(
                .generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .appStoreSync)
            await #expect(throws: (any Error).self) { try await self.store.restore() }
            try await session.setSimulatedError(nil, forAPI: .appStoreSync)
            #expect(try #require(try await access(Self.lifetime)).isGranted(at: Date()))
        }

        @Test("Ask to Buy stays pending and grants nothing until it is approved")
        func askToBuy() async throws {
            session.askToBuyEnabled = true
            let changes = store.changes()
            let observed = Task {
                for await _ in changes { return true }; return false
            }
            #expect(try await store.purchase(productID: Self.lifetime) == .pending)
            #expect(try await access(Self.lifetime)?.isGranted(at: Date()) != true)
            let identifier = try #require(session.allTransactions().first?.identifier)
            try session.approveAskToBuyTransaction(identifier: identifier)
            #expect(await observed.value)
            #expect(await isUnfinished(Self.lifetime) == false)
            try await eventually("the approved purchase grants access") {
                try await self.access(Self.lifetime)?.isGranted(at: Date()) == true
            }
        }

        @Test("A failed purchase throws and grants nothing")
        func failedPurchase() async throws {
            try await session.setSimulatedError(
                .generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .purchase)
            // StoreKit may never answer a simulated purchase error, and that must fail the test and not stop the run.
            let (ended, report) = AsyncStream<Bool>.makeStream()
            let store = store
            Task {
                do {
                    _ = try await store.purchase(productID: Self.lifetime)
                    report.yield(false)
                } catch {
                    report.yield(true)
                }
            }
            Task {
                try? await Task.sleep(for: .seconds(30))
                report.yield(false)
            }
            for await threw in ended {
                #expect(threw)
                break
            }
            try await session.setSimulatedError(nil, forAPI: .purchase)
            #expect(try await access(Self.lifetime) == nil)
        }
    }
#endif
