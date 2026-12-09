import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeTemplateRepositoryTests {
    @Test func savedTemplateCreatesFreshUnsavedDraftsAfterRestart() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("templates.store")
        let store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let tag = try VeyrandiCore.Tag(metadata: metadata, name: "Work")
        let initial = try await store.read(spaceID: fixture.space)
        let seed = try fixture.command(
            "template setup", fixture.setup().operations + [.category(category), .tag(tag)])
        let seeded = try await store.commit(seed, expectedBasis: initial.basis, at: fixture.instant)
        let amount = try Money("12.30", currency: .eur)
        let template = try EntryTemplate(
            metadata: metadata, name: "Named lunch", currency: .eur,
            candidate: .init(
                purpose: .expense, accountUnit: .init(spaceID: fixture.space, id: fixture.sourceUnit.id),
                amount: amount, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
                category: .init(spaceID: fixture.space, id: category.id)),
            details: .init(
                note: "Lunch", associations: .init(tags: [.init(spaceID: fixture.space, id: tag.id)])))
        let command = try NativeTemplatePreparation.prepare(
            template, read: seeded.read, deviceID: fixture.device,
            at: fixture.instant, operationID: UUID())
        let saved = try await store.commit(
            command, expectedBasis: seeded.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == saved.read)
        #expect(read.ledger.catalog.templates == [template])
        let today = try FinancialDate(year: 2026, month: 10, day: 22)
        let first = try NativeTemplateUse.draft(
            template, in: read.ledger, date: today, locale: Locale(identifier: "ru_RU"))
        let second = try NativeTemplateUse.draft(
            template, in: read.ledger, date: today, locale: Locale(identifier: "ru_RU"))
        #expect(first.id != second.id)
        #expect(first.operationID != second.operationID)
        #expect(first.eventID != second.eventID)
        #expect(first.date == today)
        #expect(first.amountText == "12,30")
        #expect(first.note == "Lunch")
        #expect(first.tags == [.init(spaceID: fixture.space, id: tag.id)])
        #expect(first.prepared == nil)
        #expect(try await reopened.read(spaceID: fixture.space) == read)
        #expect(read.ledger.events.isEmpty)
        let prepared = try NativeEntryPreparation.prepare(
            first, amounts: .init(amount: amount), read: read,
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try await reopened.commit(
            prepared.command, expectedBasis: read.basis, at: fixture.instant)
        #expect(accepted.read.ledger.events.count == 1)
        #expect(
            try accepted.read.ledger.events.first?.movements.first?.amount
                == Money("-12.30", currency: .eur))
        #expect(accepted.read.ledger.events.first?.eventTags == first.tags)
    }
}

extension NativeTemplateRepositoryTests {
    @Test func templateCurrencySurvivesBlankAmountAndAccountChangesNeverRelabelMoney() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("currency.store")
        let store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let usd = try AccountUnit(
            metadata: metadata,
            account: .init(spaceID: fixture.space, id: fixture.destination.id), currency: .usd)
        let selected = ScopedReference<AccountUnit>(spaceID: fixture.space, id: usd.id)
        let initial = try await store.read(spaceID: fixture.space)
        let seeded = try await store.commit(
            fixture.command("template currency setup", fixture.setup().operations + [.unit(usd)]),
            expectedBasis: initial.basis, at: fixture.instant)
        let amount = try Money("12.30", currency: .eur)
        let priced = try EntryTemplate(
            metadata: metadata, name: "Priced EUR", currency: .eur,
            candidate: .init(purpose: .expense, amount: amount))
        let first = try await store.commit(
            NativeTemplatePreparation.prepare(
                priced, read: seeded.read, deviceID: fixture.device,
                at: fixture.instant, operationID: UUID()), expectedBasis: seeded.read.basis, at: fixture.instant)
        let blank = try EntryTemplate(
            metadata: metadata, name: "Blank USD", currency: .usd,
            candidate: .init(purpose: .income))
        _ = try await store.commit(
            NativeTemplatePreparation.prepare(
                blank, read: first.read, deviceID: fixture.device,
                at: fixture.instant, operationID: UUID()), expectedBasis: first.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read.ledger.catalog.templates.last?.currency == .usd)
        var draft = try NativeTemplateUse.draft(
            priced, in: read.ledger, date: fixture.day, locale: .init(identifier: "en_US"))
        #expect(draft.source == nil)
        #expect(draft.amountCurrency == .eur)
        #expect(draft.namedTemplate == priced)
        draft.receivedText = "11"; draft.feeText = "1"; draft.rateText = "0.9"
        let changed = try draft.selectingSource(selected, in: read.ledger)
        #expect(changed.source == selected)
        #expect(changed.amountCurrency == .eur)
        #expect(changed.foreignCurrency == .eur)
        #expect(!changed.amountText.isEmpty && changed.receivedText.isEmpty)
        #expect(changed.feeText.isEmpty && changed.rateText.isEmpty)
        #expect(changed.namedTemplate?.candidate.amount == amount)
        let defaults = try NativeEntryDefaults(defaultUnits: [selected])
        let preferred = try NativeTemplateUse.draft(
            priced, in: read.ledger, date: fixture.day,
            locale: .init(identifier: "en_US"), defaults: defaults)
        #expect(preferred.source == selected)
        #expect(preferred.amountCurrency == .eur)
        #expect(preferred.foreignCurrency == .eur)
        #expect(!preferred.amountText.isEmpty)
        #expect(preferred.namedTemplate == priced)
        let empty = try NativeTemplateUse.draft(
            blank, in: read.ledger, date: fixture.day, locale: .init(identifier: "ru_RU"))
        #expect(empty.amountCurrency == .usd)
        #expect(empty.amountText.isEmpty)
        let draftURL = folder.appendingPathComponent("drafts.store")
        let drafts = try SwiftDataEntryDraftStore(storeURL: draftURL, spaceID: fixture.space)
        try await drafts.save(preferred)
        let draftRestart = try SwiftDataEntryDraftStore(storeURL: draftURL, spaceID: fixture.space)
        #expect(try await draftRestart.read(spaceID: fixture.space) == [preferred])
        var foreign = try preferred.selectingCurrency(.eur, in: read.ledger)
        foreign.amountText = "12.34"; foreign.rateText = "1.1"
        try await drafts.save(foreign)
        let foreignRestart = try SwiftDataEntryDraftStore(storeURL: draftURL, spaceID: fixture.space)
        let restored = try await foreignRestart.read(spaceID: fixture.space).first { $0.id == foreign.id }
        #expect(restored == foreign)
        #expect(restored?.foreignCurrency == .eur && restored?.rateText == "1.1")
        #expect(try await reopened.read(spaceID: fixture.space) == read)
        #expect(read.ledger.events.isEmpty)
    }
}

extension NativeTemplateRepositoryTests {
    @Test func invalidNativePurposeAndCategoryFailBeforeAnyLedgerChange() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(
            metadata: metadata, name: "Expenses", applicability: .expense,
            color: .housing)
        let book = try LedgerBook(spaceID: fixture.space, catalog: .init(categories: [category]))
        let read = try fixture.read(book)
        let transfer = try EntryTemplate(
            metadata: metadata, name: "Unsupported transfer", currency: .eur,
            candidate: .init(purpose: .transferPrincipal))
        #expect(throws: DomainValidationError.invalidValue("template fields")) {
            try NativeTemplatePreparation.prepare(
                transfer, read: read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        let income = try EntryTemplate(
            metadata: metadata, name: "Income with expense category", currency: .eur,
            candidate: .init(purpose: .income, category: .init(spaceID: fixture.space, id: category.id)))
        #expect(throws: DomainValidationError.invalidValue("template category applicability")) {
            try NativeTemplatePreparation.prepare(
                income, read: read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        #expect(read.ledger == book)
        #expect(book.catalog.templates.isEmpty && book.events.isEmpty)
    }
}
