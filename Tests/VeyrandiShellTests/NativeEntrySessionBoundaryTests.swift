import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPresentation
@testable import VeyrandiUI

@MainActor
@Suite("Entry form boundaries: adopted drafts, storage failures, edits, and accepted receipts")
struct NativeEntrySessionBoundaryTests {
    @Test func anAdoptedDraftOpensOnlyWhenTheFormIsFreeAndInThisBook() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let open = try #require(entry.draft)
        var captured = NativeEntryDraft(spaceID: entry.ledger.spaceID, date: open.date)
        captured.amountText = "8.40"; captured.note = "Synthetic capture"
        await entry.adopt(captured)
        #expect(entry.draft == open)
        #expect(await entry.discard())
        await entry.adopt(NativeEntryDraft(spaceID: SpaceID(), date: open.date))
        #expect(entry.draft == nil)
        await entry.adopt(captured)
        #expect(entry.draft == captured && entry.inputMode == .fullForm && entry.defaultSelection == .unassigned)
        #expect(await harness.drafts.read(spaceID: entry.ledger.spaceID) == [captured])
    }

    @Test func anOpenUnsavedFormIgnoresAnotherStart() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let open = try #require(entry.draft)
        await entry.start(date: open.date, kind: .income, locale: .init(identifier: "en_US"))
        #expect(entry.draft == open)
        let event = try await harness.savedExpense()
        let reopened = try #require(entry.draft)
        await entry.start(date: open.date, kind: .income, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.kind == .income && entry.draft?.id != reopened.id)
        await entry.beginEdit(event, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.kind == .income && entry.draft?.original == nil)
    }

    @Test func aStorageFailureAtStartOrDuringInputIsReported() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        await harness.drafts.setFailure(true)
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft != nil && entry.failure == .draftStorage)
        await harness.drafts.setFailure(false)
        await entry.change { $0.amountText = "3" }
        #expect(entry.failure == nil)
        await harness.drafts.setFailure(true)
        await entry.change { $0.amountText = "4" }
        #expect(entry.draft?.amountText == "4" && entry.failure == .draftStorage)
    }

    @Test func pauseAndDiscardKeepTheDraftWhenStorageFails() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let open = try #require(entry.draft)
        await harness.drafts.setFailure(true)
        #expect(await entry.pause() == false)
        #expect(entry.draft == open && entry.failure == .draftStorage)
        #expect(await entry.discard() == false)
        #expect(entry.draft == open && entry.failure == .draftStorage)
        await harness.drafts.setFailure(false)
        #expect(await entry.discard())
        #expect(await entry.pause())
        #expect(await entry.discard())
    }
}

extension NativeEntrySessionBoundaryTests {
    @Test func saveWithoutAmountsOrInAnotherCurrencyIsInvalidInput() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        #expect(!entry.saveWasBlocked)
        await entry.save(amounts: nil)
        #expect(entry.failure == .invalidInput && !entry.saved)
        #expect(entry.saveWasBlocked)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .usd)))
        #expect(entry.failure == .invalidInput && !entry.saved && entry.draft?.prepared == nil)
        #expect(await harness.repository.commands.isEmpty)
    }

    @Test func anAcceptedSaveIsNotRepeatedAndReportsAFailedCleanup() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        await harness.drafts.failRemoval(true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved && entry.failure == .draftStorage)
        #expect(entry.ledger.book?.events.count == 1)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(await harness.repository.commands.count == 1)
    }

    @Test func aStillUnknownOutcomeStaysUnresolvedOnReview() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        await harness.repository.setFailures(acknowledgement: true, read: true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        await entry.reviewAgain()
        #expect(entry.failure == .unresolved && entry.draft?.prepared == prepared && !entry.saved)
    }

    @Test func aFreshReviewThatCannotBeStoredKeepsTheOriginalCommand() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        await harness.repository.rejectOriginalSave(true)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let prepared = try #require(entry.draft?.prepared)
        await harness.drafts.setFailure(true)
        await entry.reviewAgain()
        #expect(entry.failure == .draftStorage && entry.draft?.prepared == prepared)
    }
}

extension NativeEntrySessionBoundaryTests {
    @Test func resumingAnAcceptedOriginalShowsItSaved() async throws {
        let harness = try await EntryBoundaryHarness.make()
        await harness.repository.setFailures(acknowledgement: true, read: true)
        await harness.entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(await harness.entry.pause())
        let retained = try #require(await harness.drafts.read(spaceID: harness.entry.ledger.spaceID).first)
        #expect(retained.prepared != nil)
        await harness.repository.setFailures(acknowledgement: false, read: false)
        let reopened = NativeEntrySession(ledger: harness.entry.ledger)
        await reopened.resume(retained)
        #expect(reopened.saved && reopened.draft == retained)
        #expect(await harness.repository.commands.count == 1)
    }

    @Test func resumingAnUnacceptedOriginalKeepsItOpen() async throws {
        let harness = try await EntryBoundaryHarness.make()
        await harness.repository.rejectOriginalSave(true)
        await harness.entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(await harness.entry.pause())
        let retained = try #require(await harness.drafts.read(spaceID: harness.entry.ledger.spaceID).first)
        let reopened = NativeEntrySession(ledger: harness.entry.ledger)
        await reopened.resume(retained)
        #expect(!reopened.saved && reopened.draft?.prepared == retained.prepared)
    }

    @Test func discardingAnAcceptedContextDraftRemovesItWithoutAnotherRecord() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        await entry.change { $0.overviewTripID = UUID() }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        #expect(await entry.discard())
        #expect(entry.draft == nil && entry.saved)
        #expect(await harness.drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
        #expect(entry.ledger.book?.events.count == 1)
        #expect(await harness.repository.commands.count == 1)
    }

    @Test func theOverviewLinkNeedsASavedRecordAndItsLinkedTrip() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let read = try #require(entry.ledger.financialRead)
        let content = NativeOverviewContentSession(
            store: OverviewContentTestStore(), scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
        await content.load()
        let state = try #require(content.value)
        #expect(await entry.finishOverviewLink(accepted: state) == false)
        #expect(await entry.abandonOverviewLink() == false)
        await entry.change { $0.overviewTripID = UUID() }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(await entry.finishOverviewLink(accepted: state) == false)
        #expect(entry.draft?.overviewTripID != nil)
        #expect(await entry.abandonOverviewLink())
        #expect(await entry.finishOverviewLink(accepted: state))
    }
}

extension NativeEntrySessionBoundaryTests {
    @Test func aFailedLedgerSaveIsNotSavedAndIsNotAChangedSource() async throws {
        let harness = try await EntryBoundaryHarness.make()
        await harness.repository.rejectOriginalSave(true)
        await harness.entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(harness.entry.failure == .notSaved && !harness.entry.saved && harness.entry.draft?.prepared != nil)
    }

    @Test func choosingAnotherCurrencyAccountClearsTheTypedAmount() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let dollars = try await harness.addAccount(currency: .usd)
        entry.updateInput { $0.source = dollars }
        #expect(entry.draft?.source == dollars && entry.draft?.amountText.isEmpty == true)
        entry.updateInput { $0.source = .init(spaceID: entry.ledger.spaceID, id: .init()) }
        #expect(entry.failure == .changedSource && entry.draft?.source == dollars)
    }

    @Test func destinationChangeInvalidatesTheQuoteAcrossDraftRecovery() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let usd = try await harness.addAccount(currency: .usd)
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = usd
        }
        await entry.change {
            $0.amountText = "100"; $0.receivedText = "90"; $0.rateText = "0.90"; $0.feeText = "2"
        }
        await entry.change { $0.destination = gel }
        let id = try #require(entry.draft?.id)
        #expect(await entry.pause())
        #expect(await entry.resumeSavedDraft(id: id))
        let draft = try #require(entry.draft)
        #expect(draft.amountText == "100" && draft.feeText == "2")
        #expect(draft.receivedText.isEmpty && draft.rateText.isEmpty)
        await entry.save(amounts: nil)
        #expect(!entry.saved && entry.book?.events.isEmpty == true)
        await entry.change {
            $0.receivedText = "300"; $0.rateText = "3"
        }
        let rate = try NativeEntryRate.basis(
            for: #require(entry.draft), source: .eur, destination: .gel, rates: [], locale: Locale(identifier: "en_US"))
        await entry.save(
            amounts: .init(
                amount: try Money("100", currency: .eur), received: try Money("300", currency: .gel),
                fee: try Money("2", currency: .eur), rate: rate))
        let receipt = try #require(entry.receipt)
        #expect(receipt.sourceAmount == (try Money("-102", currency: .eur)))
        #expect(receipt.credit?.amount == (try Money("300", currency: .gel)))
        #expect(receipt.fee == (try Money("2", currency: .eur)))
        let book = try #require(entry.book)
        let recent = try NativeEntryRecentOperation.recent(in: book, asOf: draft.date)
        let operation = try #require(recent.first { $0.event.id == receipt.event.id })
        #expect(operation.amount == (try Money("100", currency: .eur)))
        #expect(operation.received == receipt.credit?.amount && operation.fee == receipt.fee)
        await entry.repeatRecent(operation, date: draft.date, locale: .init(identifier: "en_US"))
        let repeated = try #require(entry.draft)
        #expect(repeated.destinationCurrency == .gel && !repeated.rateText.isEmpty && !repeated.receivedText.isEmpty)
        await entry.change { $0.destination = usd }
        let changed = try #require(entry.draft)
        #expect(changed.destinationCurrency == .usd && changed.receivedText.isEmpty && changed.rateText.isEmpty)
        #expect(await entry.canCloseWithoutConfirmation() == false)
        #expect(await entry.discard())
        #expect(entry.draft == nil && entry.book == book)
    }

    @Test(arguments: [
        ("100", "300", "3"), ("35", "107.77", "3.079142857143"), ("3", "10", "3.333333333333"),
        ("999999999999.99", "0.01", "0.00000000000001"),
    ])
    func aTransferNeedsOnlyItsTwoAmounts(sent: String, received: String, rate: String) async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = gel
        }
        await entry.change { $0.amountText = sent }
        #expect(entry.parsedAmounts() == nil)
        await entry.change { $0.receivedText = received }
        let amounts = try #require(entry.parsedAmounts())
        #expect(amounts.amount == (try Money(sent, currency: .eur)))
        #expect(amounts.received == (try Money(received, currency: .gel)))
        #expect(amounts.rate?.rate == (try ExactDecimal(rate)))
        await entry.save(amounts: amounts)
        #expect(entry.saved && entry.failure == nil)
        let event = try #require(entry.book?.events.first { $0.id == entry.draft?.eventID })
        let credit = event.movements.first { $0.accountUnit == gel }
        #expect(credit?.amount == (try Money(received, currency: .gel)))
    }

    @Test func aTransferIsRefusedWhenNoRateGivesTheReceivedAmount() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = gel
        }
        await entry.change { $0.amountText = "3" + String(repeating: "0", count: 29) }
        await entry.change { $0.receivedText = "1" }
        #expect(entry.parsedAmounts() == nil && entry.receivedIssue == .noRate)
    }

    @Test func anUnusableReceivedAmountHasAReason() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = gel
        }
        await entry.change { $0.amountText = "35" }
        #expect(entry.receivedIssue == nil)
        await entry.change { $0.receivedText = "0" }
        #expect(entry.parsedAmounts() == nil && entry.receivedIssue == .notPositive)
        await entry.change { $0.receivedText = "1.234" }
        #expect(entry.parsedAmounts() == nil && entry.receivedIssue == .unreadable)
        await entry.change { $0.receivedText = "107.77" }
        #expect(entry.parsedAmounts() != nil && entry.receivedIssue == nil)
    }

    @Test func anEditedTransferKeepsItsRateUntilAnAmountChanges() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = gel
        }
        await entry.change {
            $0.amountText = "35"; $0.receivedText = "107.77"; $0.rateText = "3.0791"
        }
        await entry.save(amounts: entry.parsedAmounts())
        #expect(entry.saved)
        let event = try #require(entry.book?.events.first { $0.id == entry.draft?.eventID })
        let accepted = try #require(event.content.conversionRates.first)
        await entry.beginEdit(event, locale: .init(identifier: "en_US"))
        await entry.change { $0.note = "Only a note" }
        #expect(entry.parsedAmounts()?.rate == accepted)
        await entry.change { $0.receivedText = "108" }
        let changed = try #require(entry.parsedAmounts()?.rate)
        #expect(changed.rate == (try ExactDecimal("3.085714285714")))
        await entry.save(amounts: entry.parsedAmounts())
        #expect(entry.saved)
    }

    @Test func aTypedTransferRateStaysWhenAnAmountFollowsIt() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let gel = try await harness.addAccount(currency: .gel)
        await entry.change {
            $0.kind = .transfer; $0.destination = gel
        }
        await entry.change { $0.amountText = "3" }
        await entry.change { $0.rateText = "0.3333333333" }
        await entry.change { $0.receivedText = "1" }
        let rate = try #require(entry.parsedAmounts()?.rate)
        #expect(rate.rate == (try ExactDecimal("0.3333333333")) && rate.provenance.source == "Manual entry")
    }

    @Test func aTransferToTheSameAccountCannotBeSaved() async throws {
        let entry = try await EntryBoundaryHarness.make().entry
        await entry.change {
            $0.kind = .transfer; $0.destination = $0.source; $0.amountText = "10"
        }
        #expect(entry.parsedAmounts() == nil)
    }

    @Test func aNewDestinationInTheSameCurrencyPreservesManualTerms() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let first = try await harness.addAccount(currency: .usd)
        let second = try await harness.addAccount(currency: .usd, name: "Cash USD")
        await entry.change {
            $0.kind = .transfer; $0.destination = first
        }
        await entry.change {
            $0.receivedText = "90"; $0.rateText = "0.90"
        }
        await entry.change { $0.destination = second }
        #expect(entry.draft?.receivedText == "90")
        #expect(entry.draft?.rateText == "0.90")
    }

    @Test func editingATransferShowsItsReceivedAmountAndFeeInTheFormLocale() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let destination = try await harness.addAccount(currency: .eur)
        await entry.change {
            $0.kind = .transfer; $0.destination = destination
        }
        await entry.save(amounts: .init(amount: try Money("100", currency: .eur), fee: try Money("2", currency: .eur)))
        let transfer = try #require(entry.ledger.book?.events.first)
        await entry.beginEdit(transfer, locale: .init(identifier: "de_DE"))
        #expect(entry.draft?.amountText == "100,00")
        #expect(entry.draft?.receivedText == "100,00")
        #expect(entry.draft?.feeText == "2,00")
        #expect(entry.draft?.original == transfer)
    }

    @Test func aRecordTheFormCannotRepresentDoesNotOpenForEditOrRepeat() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let date = try #require(entry.draft?.date)
        let expense = try await harness.savedExpense()
        let book = try #require(entry.ledger.book)
        let unit = try #require(book.units.first)
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: Date(timeIntervalSince1970: 1_790_208_000))
        let first = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("1", currency: .eur))
        let second = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("2", currency: .eur))
        let moves = try [first, second].map {
            try AccountMovement(
                metadata: metadata, component: .init(spaceID: book.spaceID, id: $0.id), unit: unit,
                amount: $0.amount.negated())
        }
        let split = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: date, recordedAt: metadata.createdAt),
            content: .init(components: [first, second], movements: moves))
        await entry.beginEdit(split, locale: .init(identifier: "en_US"))
        #expect(entry.failure == .changedSource && entry.draft?.original == nil)
        let operation = try #require(try NativeEntryRecentOperation.recent(in: book, asOf: date).first)
        #expect(operation.event == expense)
        let other = try await EntryBoundaryHarness.make()
        await other.entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        await other.entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(other.entry.failure == .changedSource && other.entry.draft?.repeatedEvent == nil)
    }

    @Test func aTemplateOpensInTheAmountFirstModeOfThePreference() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let date = try #require(entry.draft?.date)
        let template = try await harness.addTemplate()
        #expect(await entry.discard())
        await entry.startTemplate(template, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.namedTemplate == template)
        #expect(entry.inputMode == .fullForm)
        #expect(await entry.discard())
        let store = entry.ledger.entryDefaultsStore
        let current = try await store.read()
        _ = try await store.save(
            .init(mode: .amountFirst, defaultUnits: current.defaultUnits, revision: current.revision),
            expectedRevision: current.revision)
        await entry.startTemplate(template, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.namedTemplate == template)
        #expect(entry.inputMode == .amountFirst)
        #expect(entry.defaultSelection != .unassigned)
    }
}

extension NativeEntrySessionBoundaryTests {
    @Test func aRepeatKeepsItsAccountWithoutAPreferenceAndDropsAMissingPreferredAccount() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let date = try #require(entry.draft?.date)
        let expense = try await harness.savedExpense()
        let book = try #require(entry.ledger.book)
        let operation = try #require(try NativeEntryRecentOperation.recent(in: book, asOf: date).first)
        let store = entry.ledger.entryDefaultsStore
        let current = try await store.read()
        _ = try await store.save(
            .init(mode: current.mode, defaultUnits: [], revision: current.revision), expectedRevision: current.revision)
        await entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.defaultSelection == .unassigned)
        #expect(entry.draft?.source?.id == operation.source.id && entry.draft?.repeatedEvent == expense)
        #expect(await entry.discard())
        let cleared = try await store.read()
        let missing = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: .init())
        _ = try await store.save(
            .init(mode: cleared.mode, defaultUnits: [missing], revision: cleared.revision),
            expectedRevision: cleared.revision)
        await entry.repeatRecent(operation, date: date, locale: .init(identifier: "en_US"))
        #expect(entry.defaultSelection == .unavailable(missing))
        #expect(entry.draft?.source == nil && entry.draft?.repeatedEvent == expense)
        #expect(entry.ledger.book == book)
    }

    @Test func keepMineReplacesTheStaleReviewAndSavesOverTheNewerVersion() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let entry = harness.entry
        let event = try await harness.savedExpense()
        await entry.beginEdit(event, locale: .init(identifier: "en_US"))
        await entry.keepMine(amounts: .init(amount: try Money("30", currency: .eur)))
        #expect(!entry.saved && entry.draft?.prepared == nil)
        await harness.repository.rejectOriginalSave(true)
        await entry.save(amounts: .init(amount: try Money("30", currency: .eur)))
        let stale = try #require(entry.draft?.prepared)
        await harness.repository.rejectOriginalSave(false)
        let other = NativeEntrySession(ledger: entry.ledger)
        await other.beginEdit(event, locale: .init(identifier: "en_US"))
        await other.save(amounts: .init(amount: try Money("20", currency: .eur)))
        #expect(other.saved)
        let newer = try #require(entry.editConflict)
        await entry.keepMine(amounts: .init(amount: try Money("30", currency: .eur)))
        #expect(entry.saved && entry.editConflict == nil)
        #expect(entry.draft?.original == newer)
        #expect(entry.draft?.prepared?.command.identity.operationID != stale.command.identity.operationID)
        let saved = try #require(entry.ledger.book?.events.first { $0.id == event.id })
        #expect(saved.components.first?.amount == (try Money("30", currency: .eur)))
    }
}

@MainActor
private struct EntryBoundaryHarness {
    let entry: NativeEntrySession
    let repository: EntryTestRepository
    let drafts: EntryBoundaryDraftStore

    static func make() async throws -> Self {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book), drafts = EntryBoundaryDraftStore()
        let defaults = EntryTestDefaultsStore(try .init(defaultUnits: [.init(spaceID: space, id: setup.unitID)]))
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts, entryDefaultsStore: defaults, reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let entry = NativeEntrySession(ledger: ledger)
        await entry.loadDrafts()
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        await entry.change {
            $0.amountText = "12.50"; $0.note = "Retained"
        }
        return .init(entry: entry, repository: repository, drafts: drafts)
    }

    func savedExpense() async throws -> LedgerEvent {
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        try #require(entry.saved)
        return try #require(entry.ledger.book?.events.first)
    }

    func addAccount(currency: Currency, name: String? = nil) async throws -> ScopedReference<AccountUnit> {
        let read = try #require(entry.ledger.financialRead)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(
                name: name ?? "Second " + currency.code, type: .cash, opening: Money("0", currency: currency),
                date: FinancialDate(year: 2026, month: 9, day: 24)),
            spaceID: read.ledger.spaceID, deviceID: entry.ledger.deviceID, instant: Date())
        _ = try await repository.commit(command, expectedBasis: read.basis, at: Date())
        await entry.ledger.load()
        return .init(spaceID: read.ledger.spaceID, id: setup.unitID)
    }

    func addTemplate() async throws -> EntryTemplate {
        let read = try #require(entry.ledger.financialRead)
        let template = try EntryTemplate(
            metadata: .init(spaceID: read.ledger.spaceID, createdAt: Date()), name: "Named EUR",
            currency: .eur, candidate: .init(purpose: .expense, amount: Money("12.30", currency: .eur)))
        let command = try NativeTemplatePreparation.prepare(
            template, read: read, deviceID: entry.ledger.deviceID, at: Date(), operationID: UUID())
        _ = try await repository.commit(command, expectedBasis: read.basis, at: Date())
        await entry.ledger.load()
        return try #require(entry.ledger.book?.catalog.templates.first)
    }
}

private actor EntryBoundaryDraftStore: NativeEntryDraftStore {
    private var values: [UUID: NativeEntryDraft] = [:]
    private var failing = false
    private var removalFails = false
    func setFailure(_ value: Bool) { failing = value }
    func failRemoval(_ value: Bool) { removalFails = value }
    func read(spaceID: SpaceID) -> [NativeEntryDraft] { values.values.filter { $0.spaceID == spaceID } }
    func save(_ draft: NativeEntryDraft) throws {
        guard !failing else { throw EntryTestFailure.storage }
        values[draft.id] = draft
    }
    func remove(id: UUID, spaceID: SpaceID) throws {
        guard !failing, !removalFails else { throw EntryTestFailure.storage }
        guard values[id]?.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        values.removeValue(forKey: id)
    }
}

@MainActor
struct NativeAutomationEntryReviewTests {
    @Test func recordActionDraftSurvivesInterruptionAndWritesOnlyOnSave() async throws {
        let harness = try await EntryBoundaryHarness.make()
        let ledger = harness.entry.ledger
        let book = try #require(ledger.book)
        let events = book.events.count
        let formDraft = try #require(harness.entry.draft)
        let unit = try #require(book.units.first)
        let request = NativeAutomationEntryRequest(
            spaceID: book.spaceID.rawValue, kind: .expense, amountText: "7.25", currency: "EUR",
            date: formDraft.date, sourceUnitID: unit.id.rawValue, destinationUnitID: nil, categoryID: nil,
            note: "Action")
        let draft = try request.draft(in: book, locale: Locale(identifier: "en_US"))
        try await harness.drafts.save(draft)

        let reopened = NativeEntrySession(ledger: ledger)
        await reopened.loadDrafts()
        #expect(Set(reopened.retained.map(\.id)) == [formDraft.id, draft.id])
        #expect(ledger.book?.events.count == events)

        await reopened.resume(draft)
        #expect(reopened.draft?.amountText == "7.25")
        #expect(!reopened.saved)
        #expect(ledger.book?.events.count == events)

        await reopened.save(amounts: .init(amount: try Money("7.25", currency: .eur)))
        #expect(reopened.saved)
        #expect(ledger.book?.events.count == events + 1)
    }

    @Test func entryReviewNeverReplacesAnOpenSheet() {
        let id = UUID()
        let closed = makeShellState()
        closed.openEntryReview(draftID: id)
        #expect(closed.sheet == .add)
        #expect(closed.reviewDraftID == id)

        let busy = makeShellState()
        busy.sheet = .settings
        busy.openEntryReview(draftID: id)
        #expect(busy.sheet == .settings)
        #expect(busy.reviewDraftID == id)

        closed.clearEntryReview()
        #expect(closed.reviewDraftID == nil)
        #expect(closed.sheet == .add)
    }
}
