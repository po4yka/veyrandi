import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRuleRepositoryTests {
    @Test func reviewedEntryRetainsTagsAndExclusionWithoutExtraMovements() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let tag = try Tag(metadata: metadata, name: "Work")
        let seed = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try seed.applying(fixture.command("tag setup", [.tag(tag)]), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.tags = [.init(spaceID: fixture.space, id: tag.id)]
        draft.excludedFromReports = true
        let command = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book.applying(command.command, at: fixture.instant).book
        let event = try #require(accepted.events.first)
        #expect(event.eventTags == draft.tags)
        #expect(event.content.annotations.excludedFromReports)
        #expect(event.movements.count == 1)
        #expect(try event.movements.first?.amount == Money("-5", currency: .eur))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(accepted), spaceID: fixture.space) == accepted)
        let restored = try LedgerRestore.rebuild(accepted, destination: SpaceID())
        #expect(restored.book.events.first?.eventTags.count == 1)
        #expect(restored.book.events.first?.eventTags.first?.spaceID == restored.book.spaceID)
        var second = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        second.source = draft.source
        second.excludedFromReports = true
        let next = try NativeEntryPreparation.prepare(
            second, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(accepted),
            deviceID: fixture.device, instant: fixture.instant)
        let twice = try accepted.applying(next.command, at: fixture.instant).book
        #expect(try NativeEntryRecentOperation.recent(in: twice, asOf: fixture.day).count == 2)
    }

    @Test func savedRuleSuggestsOnlyNewDraftsAndDoesNotRewriteHistory() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("rules.store")
        let store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let payee = try Counterparty(metadata: metadata, name: "Exact shop", roles: [.merchant])
        let tag = try Tag(metadata: metadata, name: "Rule work")
        let tagRef = ScopedReference<VeyrandiCore.Tag>(spaceID: fixture.space, id: tag.id)
        let accountRef = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.destinationUnit.id)
        let initial = try await store.read(spaceID: fixture.space)
        let seed = try fixture.command(
            "rule catalog setup",
            fixture.setup().operations + [.category(category), .counterparty(payee), .tag(tag)])
        let seeded = try await store.commit(seed, expectedBasis: initial.basis, at: fixture.instant)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.counterparty = .init(spaceID: fixture.space, id: payee.id)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5", currency: .eur)), read: seeded.read,
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try await store.commit(
            entry.command, expectedBasis: seeded.read.basis, at: fixture.instant)
        let categoryRef = ScopedReference<VeyrandiCore.Category>(
            spaceID: fixture.space, id: category.id)
        let rule = try ClassificationRule(
            metadata: metadata, rank: 10,
            conditions: [.counterparty(.init(spaceID: fixture.space, id: payee.id))],
            action: .init(category: categoryRef, tags: [tagRef], excludedFromReports: true, accountUnit: accountRef))
        let command = try NativeRulePreparation.prepare(
            rule, read: accepted.read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        let saved = try await store.commit(
            command, expectedBasis: accepted.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == saved.read)
        #expect(read.ledger.catalog.rules == [rule])
        #expect(read.ledger.events == accepted.read.ledger.events)
        #expect(
            try NativeRuleSuggestion.resolve(draft, in: read.ledger)
                == .suggested(rule.action))
        let suggestedDraft = try NativeRuleSuggestion.applying(to: draft, in: read.ledger)
        #expect(suggestedDraft.tags == [tagRef])
        #expect(suggestedDraft.excludedFromReports)
        #expect(suggestedDraft.category == categoryRef)
        #expect(suggestedDraft.source == accountRef)
        let original = try #require(read.ledger.events.first)
        let editing = try NativeEntryDraft.editing(original, book: read.ledger)
        #expect(try NativeRuleSuggestion.resolve(editing, in: read.ledger) == .none)
        let replay = try await reopened.commit(
            command, expectedBasis: accepted.read.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.read == saved.read)
        let later = fixture.instant.addingTimeInterval(1)
        let archived = try ClassificationRule(
            id: rule.id,
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, updatedAt: later, state: .archived),
            rank: rule.rank, conditions: rule.conditions, action: rule.action)
        let archive = try NativeRulePreparation.prepare(
            archived, read: read, deviceID: fixture.device, at: later, operationID: UUID())
        let disabled = try await reopened.commit(archive, expectedBasis: read.basis, at: later)
        #expect(try NativeRuleSuggestion.resolve(draft, in: disabled.read.ledger) == .none)
        #expect(disabled.read.ledger.events == accepted.read.ledger.events)
        let current = try #require(disabled.read.ledger.catalog.rules.first)
        let active = try ClassificationRule(
            id: current.id,
            metadata: .init(
                spaceID: fixture.space, revision: current.metadata.revision, createdAt: fixture.instant,
                updatedAt: later),
            rank: current.rank, conditions: current.conditions, action: current.action)
        let restore = try NativeRulePreparation.prepare(
            active, read: disabled.read, deviceID: fixture.device, at: later, operationID: UUID())
        let enabled = try await reopened.commit(restore, expectedBasis: disabled.read.basis, at: later)
        #expect(enabled.read.ledger.catalog.rules.first?.id == rule.id)
        #expect(try NativeRuleSuggestion.resolve(draft, in: enabled.read.ledger) == .suggested(rule.action))
        let rebuilt = try LedgerRestore.rebuild(enabled.read.ledger, destination: SpaceID())
        var destination = NativeEntryDraft(spaceID: rebuilt.book.spaceID, date: fixture.day)
        destination.source = try rebuilt.reference(for: #require(draft.source))
        destination.counterparty = try rebuilt.reference(for: #require(draft.counterparty))
        let restoredCategory = try rebuilt.reference(for: categoryRef)
        let restoredTag = try rebuilt.reference(for: tagRef)
        let restoredAccount = try rebuilt.reference(for: accountRef)
        #expect(
            try NativeRuleSuggestion.resolve(destination, in: rebuilt.book)
                == .suggested(
                    .init(
                        category: restoredCategory, tags: [restoredTag], excludedFromReports: true,
                        accountUnit: restoredAccount)))
    }
}

extension NativeRuleRepositoryTests {
    @Test func payeeCorrectionArchiveAndRestoreRetainIdentityAndHistory() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("payees.store")
        let store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initial = try await store.read(spaceID: fixture.space)
        let seeded = try await store.commit(fixture.setup(), expectedBasis: initial.basis, at: fixture.instant)
        let payee = try Counterparty(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), name: "First shop", roles: [.merchant])
        func command(_ value: Counterparty, read: FinancialEngineRead) throws -> LedgerCommand {
            try NativeCatalogPreparation.prepare(
                .counterparty(value), read: read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        let created = try await store.commit(
            command(payee, read: seeded.read), expectedBasis: seeded.read.basis, at: fixture.instant)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.counterparty = .init(spaceID: fixture.space, id: payee.id)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5", currency: .eur)), read: created.read,
            deviceID: fixture.device, instant: fixture.instant)
        let posted = try await store.commit(entry.command, expectedBasis: created.read.basis, at: fixture.instant)
        let renamed = try Counterparty(
            id: payee.id, metadata: payee.metadata, name: "Renamed shop", roles: [.recipient, .person])
        let edit = try command(renamed, read: posted.read)
        let changed = try await store.commit(edit, expectedBasis: posted.read.basis, at: fixture.instant)
        #expect(throws: DomainValidationError.conflict) {
            try command(payee, read: changed.read)
        }
        func withState(_ state: LifecycleState, read: FinancialEngineRead) throws -> Counterparty {
            let current = try #require(read.ledger.catalog.counterparties.first)
            return try .init(
                id: current.id,
                metadata: .init(
                    spaceID: fixture.space, revision: current.metadata.revision, createdAt: fixture.instant,
                    state: state),
                name: current.name, roles: current.roles)
        }
        let archived = try withState(.archived, read: changed.read)
        let disabled = try await store.commit(
            command(archived, read: changed.read), expectedBasis: changed.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == disabled.read)
        let retained = try #require(read.ledger.catalog.counterparties.first)
        #expect(retained.id == payee.id)
        #expect(retained.name == "Renamed shop")
        #expect(retained.roles == [.recipient, .person])
        #expect(retained.metadata.state == .archived)
        #expect(read.ledger.events == posted.read.ledger.events)
        #expect(throws: DomainValidationError.self) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("5", currency: .eur)), read: read,
                deviceID: fixture.device, instant: fixture.instant)
        }
        let original = try #require(read.ledger.events.first)
        let correction = try NativeEntryDraft.editing(original, book: read.ledger)
        _ = try NativeEntryPreparation.prepare(
            correction, amounts: .init(amount: Money("5", currency: .eur)), read: read,
            deviceID: fixture.device, instant: fixture.instant)
        let restored = try withState(.active, read: read)
        let enabled = try await reopened.commit(
            command(restored, read: read), expectedBasis: read.basis, at: fixture.instant)
        #expect(enabled.read.ledger.catalog.counterparties.first?.id == payee.id)
        #expect(enabled.read.ledger.catalog.counterparties.first?.metadata.state == .active)
        #expect(enabled.read.ledger.events == posted.read.ledger.events)
    }
}

extension NativeRuleRepositoryTests {
    @Test(arguments: [ComponentPurpose.expense, .income, .transferPrincipal, .fee])
    func nativePurposeConditionsMatchAvailableManualEntry(purpose: ComponentPurpose) throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let read = try fixture.read(book)
        let rule = try ClassificationRule(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), rank: 1,
            conditions: [.purpose(purpose)], action: .init(excludedFromReports: true))
        func prepare() throws -> LedgerCommand {
            try NativeRulePreparation.prepare(
                rule, read: read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        if purpose == .fee {
            #expect(throws: DomainValidationError.invalidValue("native rule purpose")) { try prepare() }
        } else {
            let accepted = try book.applying(prepare(), at: fixture.instant).book
            let kind: NativeEntryKind = purpose == .expense ? .expense : purpose == .income ? .income : .transfer
            let draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: kind)
            #expect(try NativeRuleSuggestion.resolve(draft, in: accepted) == .suggested(rule.action))
            #expect(accepted.events.isEmpty)
        }
    }
}
