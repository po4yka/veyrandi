import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeBackupAttachmentTests {
    private let body = Data("synthetic receipt photo".utf8)

    private struct Scenario {
        let fixture: DataDeliveryFixture
        let source: FinancialEngineRead
        let event: LedgerEvent
        let owner: LocalIdentity
        let archive: NativeDataArchive
        let registry: SwiftDataLocalDataRegistry
    }

    private func scenario() async throws -> Scenario {
        let fixture = try await DataDeliveryFixture.make()
        let original = try #require(fixture.archive.books.first)
        let space = original.source.basis.spaceID
        let owner = try LocalIdentity(id: original.source.basis.principal, displayName: "Synthetic restore owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let unit = try #require(original.source.ledger.units.first)
        let instant = Date(timeIntervalSince1970: 200)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let amount = try Money("12.50", currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
            amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 10, day: 15), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic attachment record"), operations: [.event(event)],
            authorDeviceID: UUID())
        _ = try await repository.commit(command, expectedBasis: original.source.basis, at: instant)
        let read = try await repository.read(spaceID: space)
        let store = try SwiftDataAttachmentStore(
            storeURL: fixture.root.appending(path: NativeLocalBookStore.attachments.rawValue), spaceID: space)
        _ = try await store.add(body, contentType: NativeAttachmentContent.jpeg, to: .event(event.id), at: instant)
        let book = try NativeDataBookSnapshot(
            source: read, connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))),
            attachments: try await store.archivedAttachments(
                of: read.ledger.attachableOwners, includingContent: true))
        let archive = try NativeDataArchive(
            capturedAt: instant, books: [book], preferences: fixture.archive.preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.root, currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"),
            currentSpaceID: space, owner: owner)
        return .init(
            fixture: fixture, source: read, event: event, owner: owner, archive: archive, registry: registry)
    }

    private func protectedBackup(_ scenario: Scenario) throws -> NativeProtectedBackup {
        let prepared = try scenario.fixture.preparation.prepare(scenario.archive, format: .protectedBackup)
        guard case .protectedBackup(let backup) = prepared.payload else {
            throw DomainValidationError.conflict
        }
        return backup
    }

    private var opening: NativeDataRestorePreparation {
        .init(
            files: NativeLocalBackupFileReader(), encoder: NativeDataArchiveEncoder(),
            protection: CryptoKitNativeBackupProtection())
    }

    @Test("An attachment returns with its record after an encrypted backup and a private restore")
    func attachmentSurvivesBackupAndRestore() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let backup = try protectedBackup(scenario)
        let url = scenario.fixture.root.appending(path: "synthetic.backup")
        try backup.bytes.write(to: url)
        #expect(backup.bytes.range(of: body) == nil)
        #expect(backup.bytes.range(of: Data(body.base64EncodedString().utf8)) == nil)

        let opened = try opening.open(atURL: url, recoveryCode: backup.recoveryCode)
        #expect(opened.archive.books.first?.attachments.first?.content == body)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: opened.archive, registry: try await scenario.registry.read(),
            authority: .selectedBook(scenario.source.basis), names: ["Private recovered"])
        let accepted = try await scenario.registry.restore(review, at: Date())
        let destination = try #require(accepted.receipt.destinations.first?.book)

        let repository = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: scenario.fixture.root), spaceID: destination.spaceID,
            localOwner: scenario.owner)
        let restored = try #require(try await repository.read(spaceID: destination.spaceID).ledger.events.first)
        #expect(restored.id != scenario.event.id)
        let store = try SwiftDataAttachmentStore(
            storeURL: destination.storeURL(.attachments, in: scenario.fixture.root), spaceID: destination.spaceID)
        let attachments = try await store.attachments(for: .event(restored.id))
        let attachment = try #require(attachments.first)
        #expect(attachments.count == 1)
        #expect(attachment.attachment.metadata.spaceID == destination.spaceID)
        #expect(attachment.contentType == NativeAttachmentContent.jpeg)
        #expect(try await store.content(of: attachment.id) == body)
    }

    @Test("A restore interrupted after its intent is kept still returns the attachment")
    func recoveredRestoreReturnsTheAttachment() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let backup = try protectedBackup(scenario)
        let url = scenario.fixture.root.appending(path: "synthetic.backup")
        try backup.bytes.write(to: url)
        let opened = try opening.open(atURL: url, recoveryCode: backup.recoveryCode)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: opened.archive, registry: try await scenario.registry.read(),
            authority: .selectedBook(scenario.source.basis), names: ["Private recovered"])
        let recovery = NativeLocalRestoreRecovery(
            store: scenario.registry, encoding: NativeLocalRestoreIntentCodec(), archives: NativeDataArchiveEncoder(),
            backup: CryptoKitNativeBackupProtection(), protection: CryptoKitRestoreIntentProtection())
        _ = try await recovery.retain(opened: opened, review: review, recoveryCode: backup.recoveryCode)
        let recovered = try await recovery.recover(operationID: review.operationID, recoveryCode: backup.recoveryCode)
        #expect(recovered.review.archive.books.first?.attachments.first?.content == body)
        let accepted = try await recovery.execute(review: recovered.review, intent: recovered.intent, at: Date())
        let destination = try #require(accepted.receipt.destinations.first?.book)
        let store = try SwiftDataAttachmentStore(
            storeURL: destination.storeURL(.attachments, in: scenario.fixture.root), spaceID: destination.spaceID)
        let repository = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: scenario.fixture.root), spaceID: destination.spaceID,
            localOwner: scenario.owner)
        let restored = try #require(try await repository.read(spaceID: destination.spaceID).ledger.events.first)
        let attachment = try #require(try await store.attachments(for: .event(restored.id)).first)
        #expect(try await store.content(of: attachment.id) == body)
    }

    @Test("An attachment of a record in the trash returns with the trashed record")
    func trashedRecordKeepsItsAttachment() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let original = try #require(scenario.archive.books.first)
        let space = scenario.source.basis.spaceID
        let repository = try SwiftDataLedgerRepository(
            storeURL: scenario.fixture.root.appending(path: "ledger.sqlite"), spaceID: space,
            localOwner: scenario.owner)
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "synthetic trash",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: space, id: scenario.event.id)), revision: .initial)
                ]),
            operations: [.trashEvents([scenario.event.id])], authorDeviceID: UUID())
        _ = try await repository.commit(command, expectedBasis: scenario.source.basis, at: Date())
        let trashed = try await repository.read(spaceID: space)
        #expect(trashed.ledger.trash.first?.priorEvents.map(\.id) == [scenario.event.id])
        let book = try NativeDataBookSnapshot(
            source: trashed, connectors: .init(basis: trashed.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: trashed))),
            attachments: original.attachments)
        let archive = try NativeDataArchive(
            capturedAt: Date(), books: [book], preferences: scenario.archive.preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: try await scenario.registry.read(), authority: .selectedBook(trashed.basis),
            names: ["Private recovered"])
        let accepted = try await scenario.registry.restore(review, at: Date())
        let destination = try #require(accepted.receipt.destinations.first?.book)
        let restoredRepository = try SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: scenario.fixture.root), spaceID: destination.spaceID,
            localOwner: scenario.owner)
        let restored = try await restoredRepository.read(spaceID: destination.spaceID)
        let event = try #require(restored.ledger.trash.first?.priorEvents.first)
        let store = try SwiftDataAttachmentStore(
            storeURL: destination.storeURL(.attachments, in: scenario.fixture.root), spaceID: destination.spaceID)
        let attachment = try #require(try await store.attachments(for: .event(event.id)).first)
        #expect(try await store.content(of: attachment.id) == body)
    }

    @Test("A changed or cut backup file is refused before any store changes")
    func tamperedAndTruncatedFilesAreRefused() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let before = try await scenario.registry.read()
        let backup = try protectedBackup(scenario)
        let url = scenario.fixture.root.appending(path: "synthetic.backup")

        // Change a ciphertext byte, not a file byte: a file byte can be the `\/` escape of a base64 slash,
        // and the envelope check then correctly refuses the file before authentication.
        var envelope = try JSONDecoder().decode([String: Data].self, from: backup.bytes)
        var sealed = try #require(envelope["sealed"])
        sealed[sealed.startIndex + sealed.count / 2] ^= 1
        envelope["sealed"] = sealed
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(envelope).write(to: url)
        #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            _ = try opening.open(atURL: url, recoveryCode: backup.recoveryCode)
        }

        try backup.bytes.prefix(backup.bytes.count / 2).write(to: url)
        #expect(throws: NativeBackupProtectionError.invalidEnvelope) {
            _ = try opening.open(atURL: url, recoveryCode: backup.recoveryCode)
        }
        #expect(try await scenario.registry.read() == before)
    }

    @Test("An authenticated backup without attachment content is refused as partial")
    func authenticatedBackupWithoutContentIsRefused() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let partial = try NativeDataArchiveEncoder().encode(scenario.archive.withoutAttachmentContent())
        let sealed = try CryptoKitNativeBackupProtection().seal(partial)
        let url = scenario.fixture.root.appending(path: "partial.backup")
        try sealed.bytes.write(to: url)
        #expect(throws: NativeBackupProtectionError.incompleteAttachments) {
            _ = try opening.open(atURL: url, recoveryCode: sealed.recoveryCode)
        }
        let before = try await scenario.registry.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: scenario.archive.withoutAttachmentContent(), registry: before,
            authority: .selectedBook(scenario.source.basis), names: ["Partial"])
        await #expect(throws: NativeBackupProtectionError.incompleteAttachments) {
            _ = try await scenario.registry.restore(review, at: Date())
        }
        #expect(try await scenario.registry.read() == before)
    }

    @Test("Attachment content that does not match its descriptor does not decode")
    func changedContentFailsItsChecksum() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        var bytes = try NativeDataArchiveEncoder().encode(scenario.archive)
        let original = Data(body.base64EncodedString().utf8)
        let range = try #require(bytes.range(of: original))
        var changed = body
        changed[0] ^= 0xFF
        bytes.replaceSubrange(range, with: Data(changed.base64EncodedString().utf8))
        #expect(throws: (any Error).self) { _ = try NativeDataArchiveEncoder().decode(bytes) }
        let attachment = try #require(scenario.archive.books.first?.attachments.first?.attachment)
        #expect(throws: NativeAttachmentFailure.damaged) {
            _ = try NativeArchivedAttachment(attachment: attachment, content: changed)
        }
    }

    @Test("An attachment of a record that the book does not hold cannot enter an archive")
    func unknownRecordIsRefused() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let book = try #require(scenario.archive.books.first)
        let original = try #require(book.attachments.first)
        let orphan = try NativeArchivedAttachment(
            attachment: .init(attachment: original.attachment.attachment, owner: .event(.init())), content: body)
        #expect(throws: DomainValidationError.self) {
            _ = try NativeDataBookSnapshot(
                source: book.source, connectors: book.connectors, inputs: book.inputs, attachments: [orphan])
        }
    }

    @Test("A readable file lists attachments and leaves their content out")
    func readableFilesLeaveContentOut() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        for format in [NativeDataDeliveryFormat.json, .recordCSV] {
            let prepared = try scenario.fixture.preparation.prepare(scenario.archive, format: format)
            #expect(prepared.payload.bytes.range(of: Data(body.base64EncodedString().utf8)) == nil)
            #expect(prepared.archive.books.first?.attachments.count == 1)
            #expect(prepared.archive.books.first?.attachments.first?.content == nil)
        }
    }

    @Test("A retained delivery keeps the checksum of its file and does not grow the next backup")
    func deliveryHistoryDoesNotCarryEarlierBackups() async throws {
        let scenario = try await scenario()
        defer { scenario.fixture.dispose() }
        let prepared = try scenario.fixture.preparation.prepare(scenario.archive, format: .protectedBackup)
        let output = NativeDataDeliveryOutput(kind: .protectedBackup, bytes: prepared.payload.bytes)
        #expect(output.byteCount == prepared.payload.bytes.count)
        #expect(output.checksum == NativeAttachmentContent.checksum(prepared.payload.bytes))
        let history = try NativeDataDeliveryHistory(
            identity: .init(
                artifactID: prepared.id,
                registry: try await scenario.registry.read().basis, archiveID: prepared.archive.id,
                capturedAt: prepared.archive.capturedAt, revision: .initial),
            facts: prepared.archive.books.map(\.source), output: output,
            lifecycle: .init(state: .completed, attemptID: nil, unknownAttemptID: nil))
        let book = try #require(scenario.archive.books.first)
        let next = try NativeDataArchive(
            capturedAt: scenario.archive.capturedAt, books: [book], preferences: scenario.archive.preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: [history]))
        let bytes = try NativeDataArchiveEncoder().encode(next)
        #expect(try NativeDataArchiveEncoder().decode(bytes) == next)
        #expect(bytes.range(of: Data(prepared.payload.bytes.base64EncodedString().utf8)) == nil)
    }

    @Test("A backup over the size limit is refused and an attachment-sized file fits")
    func sizeLimitIsExplicit() async throws {
        #expect(CryptoKitNativeBackupProtection.maximumPlaintextBytes == NativeBackupLimits.archiveBytes)
        #expect(NativeBackupLimits.archiveBytes >= 12 * NativeAttachmentContent.byteLimit)
        #expect(NativeBackupLimits.artifactBytes >= NativeBackupLimits.archiveBytes * 4 / 3 + 4096)
        let protection = CryptoKitNativeBackupProtection()
        let sealed = try protection.seal(Data(repeating: 7, count: 20 * 1024 * 1024))
        let opened = try protection.open(sealed.bytes, recoveryCode: sealed.recoveryCode)
        #expect(opened.plaintext.count == 20 * 1024 * 1024)
        #expect(throws: NativeBackupProtectionError.tooLarge) {
            _ = try protection.seal(Data(count: NativeBackupLimits.archiveBytes + 1))
        }
    }
}
