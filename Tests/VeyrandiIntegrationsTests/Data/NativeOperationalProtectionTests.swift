import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiIntegrations
import VeyrandiPersistence

#if os(macOS)
    struct NativeOperationalProtectionTests {
        @Test func agentRegistrationUsesOneKeychainEntryPerGrantAcrossReopening() async throws {
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let first = keychain.automation(), second = keychain.automation()
            let grant = UUID(), other = UUID()
            let initial = "Synthetic first registration", renewed = "Synthetic revised registration"
            #expect(try first.registeredToken(for: grant) == nil)
            async let firstWrite: Void = first.saveRegistration(initial, for: grant)
            async let secondWrite: Void = second.saveRegistration(renewed, for: grant)
            _ = try await (firstWrite, secondWrite)
            let stored = try #require(try keychain.automation().registeredToken(for: grant))
            #expect([initial, renewed].contains(stored))
            try second.saveRegistration(renewed, for: grant)
            try first.saveRegistration(initial, for: other)
            #expect(try first.registeredToken(for: grant) == renewed)
            try second.removeRegistration(for: grant)
            try first.removeRegistration(for: grant)
            #expect(try first.registeredToken(for: grant) == nil)
            #expect(try second.registeredToken(for: other) == initial)
        }

        @Test func automationSealUsesOneKeyAndRejectsAnEarlierGrantFileAcrossReopening() async throws {
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let first = keychain.automation().seal, second = keychain.automation().seal
            let bytes = Data("Synthetic review".utf8)
            async let one = first.seal(bytes, as: "test-review")
            async let two = second.seal(bytes, as: "test-review")
            let documents = try await (one, two)
            #expect(try second.open(documents.0, as: "test-review") == bytes)
            #expect(try first.open(documents.1, as: "test-review") == bytes)

            let file = keychain.folder.appending(path: "test-grants.json")
            let grants = NativePersonalAPIStore(url: file, seal: first)
            let now = Date(timeIntervalSince1970: 1_800_000_000)
            let original = try grants.issue(name: "Synthetic agent", scope: .read, lifetime: .days(1), at: now)
            let earlier = try Data(contentsOf: file)
            let reopened = NativePersonalAPIStore(url: file, seal: keychain.automation().seal)
            #expect(try reopened.authorize(original.token, for: .read, at: now).id == original.grant.id)
            try reopened.revoke(original.grant.id, at: now)
            try earlier.write(to: file)
            #expect(throws: NativeAutomationSealError.invalid) { try reopened.readGrants() }
            #expect(throws: NativePersonalAPIError.unknown) {
                try reopened.authorize(original.token, for: .read, at: now)
            }
        }

        @Test func realDeviceKeyAndCipherRemainScopedAcrossReopen() async throws {
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let service = "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)"
            let first = try keychain.store(service: service)
            let second = try keychain.store(service: service)
            let registry = NativeLocalRegistryBasis(storeID: UUID(), principal: .init(), revision: .initial)
            let context = try NativeDataOperationalContext(
                artifactID: UUID(), registry: registry,
                revision: .initial, sourceSpaceIDs: [SpaceID()])
            let plaintext = Data("Synthetic retained recovery code and archive".utf8)
            let cipher = try await CryptoKitDataOperationalProtection(keys: first).seal(plaintext, context: context)
            #expect(cipher.range(of: plaintext) == nil)
            #expect(
                try await CryptoKitDataOperationalProtection(keys: second).open(cipher, context: context) == plaintext)
            let changed = try NativeDataOperationalContext(
                artifactID: UUID(), registry: registry,
                revision: .initial, sourceSpaceIDs: context.sourceSpaceIDs)
            await #expect(throws: NativeDataOperationalProtectionError.unavailable) {
                try await CryptoKitDataOperationalProtection(keys: second).open(cipher, context: changed)
            }
            let sameKey =
                try await first.key(
                    registryStoreID: registry.storeID, artifactID: context.artifactID, createIfMissing: false)
                == second.key(registryStoreID: registry.storeID, artifactID: context.artifactID, createIfMissing: false)
            #expect(sameKey)
        }
        @Test func actualPreparedBytesAndCodeSurviveProtectedDiskReopen() async throws {
            let fixture = try await DataDeliveryFixture.make()
            defer { fixture.dispose() }
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let keys = try keychain.store(service: "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)")
            let crypto = CryptoKitDataOperationalProtection(keys: keys)
            let source = try #require(fixture.archive.books.first?.source)
            let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: fixture.root,
                currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"), currentSpaceID: source.basis.spaceID,
                owner: owner)
            let current = try await registry.read()
            let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
            let store = SwiftDataDeferredDeliveryStore(rootURL: fixture.root, owner: owner, protection: crypto)
            let retained = try await store.save(
                .init(prepared: prepared, registry: current.basis), expectedRevision: nil)
            let reopened = SwiftDataDeferredDeliveryStore(rootURL: fixture.root, owner: owner, protection: crypto)
            #expect(try await reopened.read(artifactID: prepared.id) == retained)
            #expect(retained.prepared == prepared && retained.state == .awaitingReview)
            let disk = try Data(contentsOf: fixture.root.appending(path: "delivery-jobs.sqlite"))
            #expect(disk.range(of: Data("Synthetic delivery account".utf8)) == nil)
            if case .protectedBackup(let backup) = prepared.payload {
                #expect(disk.range(of: backup.recoveryCode.keyMaterial) == nil)
            }
        }

        @Test func originalInFlightAttemptResumesAsUnknownWithoutAutomaticPresentation() async throws {
            let fixture = try await DataDeliveryFixture.make()
            defer { fixture.dispose() }
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let keys = try keychain.store(service: "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)")
            let crypto = CryptoKitDataOperationalProtection(keys: keys)
            let source = try #require(fixture.archive.books.first?.source)
            let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: fixture.root,
                currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"), currentSpaceID: source.basis.spaceID,
                owner: owner)
            let basis = try await registry.read().basis
            let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
            let originalAttempt = UUID()
            let store = SwiftDataDeferredDeliveryStore(rootURL: fixture.root, owner: owner, protection: crypto)
            let retained = try await store.save(
                .init(
                    prepared: prepared, registry: basis,
                    state: .delivering, attemptID: originalAttempt), expectedRevision: nil)
            let resumed = try await NativeDataDeliveryJob.resume(artifactID: prepared.id, store: store)
            let projection = try await resumed.snapshot()
            #expect(projection.state == .unknown && projection.attemptID == nil && projection.prepared == prepared)
            let pending = try #require(try await store.read(artifactID: prepared.id))
            #expect(pending.unknownAttemptID == originalAttempt && pending.revision > retained.revision)
            await #expect(throws: DomainValidationError.conflict) {
                try await resumed.record(.cancelled, operationID: prepared.id, attemptID: UUID())
            }
            try await resumed.record(.cancelled, operationID: prepared.id, attemptID: originalAttempt)
            #expect(try await resumed.snapshot().state == .cancelled)
        }

        private func stateAfterLateReport(
            _ outcome: NativeDataDeliveryOutcome
        ) async throws -> NativeDataDeliveryState {
            let fixture = try await DataDeliveryFixture.make()
            defer { fixture.dispose() }
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let keys = try keychain.store(service: "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)")
            let crypto = CryptoKitDataOperationalProtection(keys: keys)
            let source = try #require(fixture.archive.books.first?.source)
            let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: fixture.root,
                currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"), currentSpaceID: source.basis.spaceID,
                owner: owner)
            let basis = try await registry.read().basis
            let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
            let originalAttempt = UUID()
            let store = SwiftDataDeferredDeliveryStore(rootURL: fixture.root, owner: owner, protection: crypto)
            _ = try await store.save(
                .init(prepared: prepared, registry: basis, state: .delivering, attemptID: originalAttempt),
                expectedRevision: nil)
            let resumed = try await NativeDataDeliveryJob.resume(artifactID: prepared.id, store: store)
            try await resumed.record(outcome, operationID: prepared.id, attemptID: originalAttempt)
            return try await resumed.snapshot().state
        }

        @Test func lateFailedReportOfTheOriginalAttemptSettlesAsFailed() async throws {
            #expect(try await stateAfterLateReport(.failed) == .failed)
        }

        @Test func lateUnknownReportOfTheOriginalAttemptStaysUnknown() async throws {
            #expect(try await stateAfterLateReport(.unknown) == .unknown)
        }

        @Test func lateCompleteReportOfTheOriginalAttemptSettlesAsCompleted() async throws {
            #expect(try await stateAfterLateReport(.complete) == .completed)
        }

        @Test func persistedConsentAttemptsAndLateCallbacksKeepOneOriginalArtifact() async throws {
            let fixture = try await DataDeliveryFixture.make()
            defer { fixture.dispose() }
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let keys = try keychain.store(service: "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)")
            let crypto = CryptoKitDataOperationalProtection(keys: keys)
            let source = try #require(fixture.archive.books.first?.source)
            let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: fixture.root,
                currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"), currentSpaceID: source.basis.spaceID,
                owner: owner)
            let basis = try await registry.read().basis
            let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
            guard case .protectedBackup(let backup) = prepared.payload else {
                Issue.record("wrong artifact kind"); return
            }
            let store = SwiftDataDeferredDeliveryStore(rootURL: fixture.root, owner: owner, protection: crypto)
            let job = try await NativeDataDeliveryJob.retain(prepared: prepared, registry: basis, store: store)
            await #expect(throws: DomainValidationError.self) { try await job.begin(operationID: prepared.id) }
            try await job.confirmRecoveryCode(backup.recoveryCode, operationID: prepared.id)
            let original = try await job.begin(operationID: prepared.id)
            try await job.record(.unknown, operationID: prepared.id, attemptID: original.id)
            let reopened = try await NativeDataDeliveryJob.resume(artifactID: prepared.id, store: store)
            try await reopened.retry(operationID: prepared.id)
            let second = try await reopened.begin(operationID: prepared.id)
            #expect(second.id != original.id && second.bytes == original.bytes)
            await #expect(throws: DomainValidationError.self) {
                try await reopened.record(.complete, operationID: prepared.id, attemptID: original.id)
            }
            try await reopened.record(.unknown, operationID: prepared.id, attemptID: second.id)
            try await reopened.retry(operationID: prepared.id)
            try await reopened.record(.complete, operationID: prepared.id, attemptID: second.id)
            #expect(try await reopened.snapshot().state == .completed)
            #expect(try await reopened.snapshot().prepared == prepared)
        }

        @Test func acceptedSourceRetirementBlocksOldActorsAndRetiresOriginalCipher() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let source = try #require(fixture.prepared.archive.books.first?.source)
            let basis = try await fixture.registry.read().basis
            _ = try await fixture.store.save(.init(prepared: fixture.prepared, registry: basis), expectedRevision: nil)
            let review = try await fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
            let accepted = try await fixture.registry.delete(review, at: Date(timeIntervalSince1970: 200))
            await #expect(throws: DomainValidationError.self) {
                try await fixture.store.read(artifactID: fixture.prepared.id)
            }
            let fresh = try await fixture.registry.prepareSyncedCreation(
                spaceID: source.basis.spaceID, name: "Rejoined book")
            let rejoined = try await fixture.registry.createSyncedBook(fresh, at: Date(timeIntervalSince1970: 210))
            #expect(try await fixture.store.pending().isEmpty)
            await #expect(throws: DomainValidationError.self) {
                try await fixture.store.read(artifactID: fixture.prepared.id)
            }
            #expect(
                try await fixture.store.retire(
                    operationID: accepted.receipt.operationID, expected: rejoined.registry.basis) == .complete)
            #expect(try await fixture.store.read(artifactID: fixture.prepared.id) == nil)
            await #expect(throws: DomainValidationError.self) {
                try await fixture.store.save(.init(prepared: fixture.prepared, registry: basis), expectedRevision: nil)
            }
        }

        @Test func actualBeforeSaveReadOnlyLostAcknowledgementAndCASKeepOriginalState() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let basis = try await fixture.registry.read().basis
            let initial = try NativeDeferredDataDelivery(prepared: fixture.prepared, registry: basis)
            let failed = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: fixture.crypto,
                commitObserver: { stage in if stage == .beforeSave { throw DeferredDeliveryDiskError.interrupted } })
            await #expect(throws: DeferredDeliveryDiskError.interrupted) {
                try await failed.save(initial, expectedRevision: nil)
            }
            #expect(try await fixture.store.read(artifactID: initial.prepared.id) == nil)
            let lost = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: fixture.crypto,
                commitObserver: { stage in
                    if stage == .afterSaveBeforeAcknowledgement { throw DeferredDeliveryDiskError.interrupted }
                })
            await #expect(throws: DeferredDeliveryDiskError.interrupted) {
                try await lost.save(initial, expectedRevision: nil)
            }
            let original = try #require(try await fixture.store.read(artifactID: initial.prepared.id))
            let readonly = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: fixture.crypto, storageAllowsSave: false)
            let changed = try NativeDeferredDataDelivery(
                prepared: original.prepared, registry: basis,
                revision: original.revision, state: .ready)
            await #expect(throws: (any Error).self) {
                try await readonly.save(changed, expectedRevision: original.revision)
            }
            #expect(try await fixture.store.read(artifactID: initial.prepared.id) == original)
            let saved = try await fixture.store.save(changed, expectedRevision: original.revision)
            await #expect(throws: DomainValidationError.conflict) {
                try await fixture.store.save(changed, expectedRevision: original.revision)
            }
            #expect(try await fixture.store.read(artifactID: initial.prepared.id) == saved)
        }

        @Test func keyCleanupFailureSurvivesRestartWithoutOriginalFinancialPayload() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let source = try #require(fixture.prepared.archive.books.first?.source)
            let basis = try await fixture.registry.read().basis
            _ = try await fixture.store.save(.init(prepared: fixture.prepared, registry: basis), expectedRevision: nil)
            let deleted = try await fixture.registry.delete(
                fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil),
                at: Date(timeIntervalSince1970: 200))
            let unavailable = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: RemovalFailureProtection(actual: fixture.crypto))
            #expect(
                try await unavailable.retire(operationID: deleted.receipt.operationID, expected: deleted.registry.basis)
                    == .deferred)
            #expect(try await fixture.store.read(artifactID: fixture.prepared.id) == nil)
            #expect(try await fixture.store.pendingKeyCleanup() == [deleted.receipt.operationID])
            let reopened = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner, protection: fixture.crypto)
            #expect(
                try await reopened.retire(operationID: deleted.receipt.operationID, expected: deleted.registry.basis)
                    == .complete)
            #expect(try await reopened.pendingKeyCleanup().isEmpty)
            let originalContext = try NativeDataOperationalContext(
                artifactID: fixture.prepared.id, registry: basis,
                revision: .initial, sourceSpaceIDs: [source.basis.spaceID])
            await #expect(throws: NativeDataOperationalProtectionError.unavailable) {
                try await fixture.crypto.open(Data([1]) + Data(repeating: 0, count: 28), context: originalContext)
            }
        }

    }
    extension NativeOperationalProtectionTests {
        @Test func authenticatedMetadataAndIndependentArtifactKeysRejectTampering() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let basis = try await fixture.registry.read().basis
            let source = try #require(fixture.prepared.archive.books.first?.source)
            let context = try NativeDataOperationalContext(
                artifactID: fixture.prepared.id, registry: basis,
                revision: .initial, sourceSpaceIDs: [source.basis.spaceID])
            let plaintext = Data("Synthetic protected delivery".utf8)
            let first = try await fixture.crypto.seal(plaintext, context: context)
            let second = try await fixture.crypto.seal(plaintext, context: context)
            #expect(first != second)
            var damaged = first; damaged[damaged.count - 1] ^= 1
            await #expect(throws: NativeDataOperationalProtectionError.authenticationFailed) {
                try await fixture.crypto.open(damaged, context: context)
            }
            let changed = try NativeDataOperationalContext(
                artifactID: fixture.prepared.id, registry: basis,
                revision: .initial.advanced(), sourceSpaceIDs: [source.basis.spaceID])
            await #expect(throws: NativeDataOperationalProtectionError.authenticationFailed) {
                try await fixture.crypto.open(first, context: changed)
            }
            let other = try NativeDataOperationalContext(
                artifactID: UUID(), registry: basis,
                revision: .initial, sourceSpaceIDs: [source.basis.spaceID])
            let otherBytes = try await fixture.crypto.seal(plaintext, context: other)
            try await fixture.crypto.removeKey(context: context)
            #expect(try await fixture.crypto.open(otherBytes, context: other) == plaintext)
            await #expect(throws: NativeDataOperationalProtectionError.unavailable) {
                try await fixture.crypto.open(first, context: context)
            }
        }
    }

    extension NativeOperationalProtectionTests {
        @Test func multiBookKeysRetireWithoutRemovingOtherJobs() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let first = try #require(fixture.prepared.archive.books.first?.source)
            let restored = try await fixture.registry.restore(
                .prepare(
                    archive: fixture.actual.archive,
                    registry: fixture.registry.read(), authority: .selectedBook(first.basis),
                    names: ["Synthetic other space"]),
                at: Date(timeIntervalSince1970: 200))
            let other = try #require(restored.receipt.destinations.first?.book)
            let repository = try SwiftDataLedgerRepository(
                storeURL: other.ledgerURL(in: fixture.actual.root),
                spaceID: other.spaceID, localOwner: fixture.owner, clock: Date.init)
            let second = try await repository.read(spaceID: other.spaceID)
            let selected = try await fixture.registry.select(
                fixture.registry.prepareSelection(
                    spaceID: first.basis.spaceID,
                    source: second.basis), at: Date(timeIntervalSince1970: 201))
            let otherSnapshot = try NativeDataBookSnapshot(
                source: second,
                connectors: .init(basis: second.basis, connections: [], receipts: []),
                inputs: .init(
                    drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                    local: .init(cancelledCommands: [], overview: .fresh(for: second))))
            let shared = try NativeDataArchive(
                capturedAt: Date(timeIntervalSince1970: 202),
                books: fixture.actual.archive.books + [otherSnapshot], preferences: fixture.actual.archive.preferences,
                evidence: .init(protectedRestores: [], deliveryHistory: []))
            let otherArchive = try NativeDataArchive(
                capturedAt: Date(timeIntervalSince1970: 202),
                books: [otherSnapshot], preferences: fixture.actual.archive.preferences,
                evidence: .init(protectedRestores: [], deliveryHistory: []))
            let multiple = try fixture.actual.preparation.prepare(shared, format: .json)
            let separate = try fixture.actual.preparation.prepare(otherArchive, format: .json)
            _ = try await fixture.store.save(
                .init(prepared: multiple, registry: selected.registry.basis), expectedRevision: nil)
            let kept = try await fixture.store.save(
                .init(prepared: separate, registry: selected.registry.basis), expectedRevision: nil)
            let deletedFirst = try await fixture.registry.delete(
                fixture.registry.prepareDeletion(
                    source: first.basis,
                    replacementSpaceID: second.basis.spaceID), at: Date(timeIntervalSince1970: 203))
            let deferred = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: RemovalFailureProtection(actual: fixture.crypto))
            #expect(
                try await deferred.retire(
                    operationID: deletedFirst.receipt.operationID, expected: deletedFirst.registry.basis) == .deferred)
            #expect(try await fixture.store.read(artifactID: separate.id) == kept)
            let deletedSecond = try await fixture.registry.delete(
                fixture.registry.prepareDeletion(
                    source: second.basis,
                    replacementSpaceID: nil), at: Date(timeIntervalSince1970: 204))
            #expect(
                try await fixture.store.retire(
                    operationID: deletedSecond.receipt.operationID, expected: deletedSecond.registry.basis) == .complete
            )
            #expect(try await fixture.store.pendingKeyCleanup().isEmpty)
            #expect(try await fixture.store.read(artifactID: multiple.id) == nil)
            #expect(try await fixture.store.read(artifactID: separate.id) == nil)
        }
    }

#endif
