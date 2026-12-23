import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    private struct Opening {
        let entry: NativeEntrySession
        let date: FinancialDate
        let drafts: EntryTestDraftStore
        let repository: EntryTestRepository
    }

    private func opening() async throws -> Opening {
        let (entry, repository, drafts) = try await harness(useReadFailureStore: true)
        let date = try #require(entry.draft?.date)
        #expect(await entry.discard())
        return .init(
            entry: NativeEntrySession(ledger: entry.ledger), date: date, drafts: drafts, repository: repository)
    }

    private var english: Locale { .init(identifier: "en_US") }

    @Test func theFormStartsBeforeTheStoresAnswerAndKeepsTheTypedAmount() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date, drafts = open.drafts
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        let first = try #require(entry.draft)
        #expect(entry.inputMode == .amountFirst)
        #expect(entry.draftReadState == .notLoaded)
        entry.updateInput { $0.amountText = "12.50" }
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        await entry.flushInput()
        #expect(entry.draft?.id == first.id)
        #expect(entry.draft?.amountText == "12.50")
        #expect(entry.draft?.source != nil)
        #expect(entry.draftReadState == .ready)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).map(\.id) == [first.id])
        #expect(await entry.canCloseWithoutConfirmation() == false)
    }

    @Test func anUntouchedFormClosesWithNoQuestionAndGivesTheSameDraftAsAStart() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        let opened = try #require(entry.draft)
        #expect(await entry.canCloseWithoutConfirmation())
        #expect(await entry.discard())
        await entry.start(date: date, locale: english, mode: .amountFirst, followsDateMode: true)
        #expect(entry.draft?.source == opened.source)
        #expect(entry.draft?.category == opened.category)
        #expect(entry.draft?.date == opened.date)
    }

    @Test func aFailedReadReturnsAnUntouchedFormToTheMethodsAndKeepsTypedInput() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        let storage = try #require(entry.ledger.draftStore as? EntryReadFailureStore)
        await storage.failReads(true)
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true) == false)
        #expect(entry.draft == nil)
        #expect(entry.failure == .draftStorage)

        let typed = NativeEntrySession(ledger: entry.ledger)
        typed.startAtOnce(date: date, locale: english, mode: .amountFirst)
        typed.updateInput { $0.amountText = "8" }
        await typed.flushInput()
        #expect(await typed.finishStart(date: date, locale: english, followsDateMode: true))
        #expect(typed.draft?.amountText == "8")
        #expect(typed.failure == .draftStorage)
    }

    @Test func aFormThatClosesBeforeTheStoresAnswerStaysClosed() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        #expect(await entry.discard())
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        #expect(entry.draft == nil)
    }

    private func secondDefaultAccount(
        in open: Opening
    ) async throws -> ScopedReference<AccountUnit> {
        let ledger = open.entry.ledger
        let read = try #require(ledger.financialRead)
        let setup = NativeAccountSetup(), date = try FinancialDate(year: 2026, month: 9, day: 24)
        let command = try setup.command(
            .init(name: "Second", type: .cash, opening: Money("0", currency: .usd), date: date),
            spaceID: ledger.spaceID, deviceID: ledger.deviceID, instant: Date())
        _ = try await open.repository.commit(command, expectedBasis: read.basis, at: Date())
        await ledger.load()
        let unit = ScopedReference<AccountUnit>(spaceID: ledger.spaceID, id: setup.unitID)
        let store = ledger.entryDefaultsStore, current = try await store.read()
        _ = try await store.save(
            .init(defaultUnits: [unit], revision: current.revision),
            expectedRevision: current.revision)
        return unit
    }

    @Test func theDefaultAccountArrivesAfterAnAmountIsTyped() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        let unit = try await secondDefaultAccount(in: open)
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        #expect(entry.draft?.source == nil)
        entry.updateInput { $0.amountText = "12" }
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        #expect(entry.draft?.source == unit)
        #expect(entry.draft?.amountText == "12")
        #expect(entry.draft?.amountCurrency == .usd)
    }

    @Test func aTripKeepsItsTravelAccountAndClosesWithNoQuestion() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date, drafts = open.drafts
        let units = try #require(entry.ledger.book?.units)
        _ = try await secondDefaultAccount(in: open)
        let travel = ScopedReference<AccountUnit>(spaceID: entry.ledger.spaceID, id: try #require(units.first).id)
        let trip = UUID()
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst, tripID: trip, travel: travel)
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true, travel: travel))
        #expect(entry.draft?.source == travel)
        #expect(entry.draft?.overviewTripID == trip)
        #expect(await entry.canCloseWithoutConfirmation())
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).first?.source == travel)
    }

    @Test func aCurrencyChosenBeforeTheDefaultsArriveStays() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        let book = try #require(entry.book)
        let chosen = try #require(entry.draft).selectingCurrency(.usd, in: book)
        entry.updateInput { $0 = chosen }
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        entry.updateInput { $0.amountText = "5" }
        #expect(entry.draft?.foreignCurrency == .usd)
        #expect(entry.draft?.amountCurrency == .usd)
    }

    @Test func clearedInputLeavesNoDraftAfterAFailedRead() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date, drafts = open.drafts
        let storage = try #require(entry.ledger.draftStore as? EntryReadFailureStore)
        await storage.failReads(true)
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        entry.updateInput { $0.amountText = "1" }
        entry.updateInput { $0.amountText = "" }
        await entry.flushInput()
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true) == false)
        #expect(entry.draft == nil)
        #expect(await drafts.read(spaceID: entry.ledger.spaceID).isEmpty)
    }

    @Test func theOpenDraftIsNotListedAsARetainedDraft() async throws {
        let open = try await opening()
        let entry = open.entry, date = open.date
        entry.startAtOnce(date: date, locale: english, mode: .amountFirst)
        entry.updateInput { $0.amountText = "4" }
        await entry.flushInput()
        #expect(await entry.finishStart(date: date, locale: english, followsDateMode: true))
        #expect(entry.retained.isEmpty)
    }
}
