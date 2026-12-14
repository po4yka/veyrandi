import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiUI

private actor MemoryPurchaseStore: NativePurchaseDecisionStore {
    private(set) var stored = NativePurchaseBook()
    private(set) var saves = 0
    private var readFails = false
    private var readFailsAfterConflict = false
    private var duringSave: (@Sendable () throws -> Void)?

    func read() throws -> NativePurchaseBook {
        if readFails { throw DomainValidationError.invalidState("synthetic read") }
        return stored
    }

    private var pauses = false
    private var paused: [CheckedContinuation<Void, Never>] = []

    func save(_ book: NativePurchaseBook, expectedRevision: Revision) async throws -> NativePurchaseBook {
        if pauses { await withCheckedContinuation { paused.append($0) } }
        try duringSave?()
        guard stored.revision == expectedRevision else {
            if readFailsAfterConflict { readFails = true }
            throw DomainValidationError.conflict
        }
        stored = book.with(revision: try expectedRevision.advanced())
        saves += 1
        return stored
    }

    func saveElsewhere(_ book: NativePurchaseBook) throws {
        stored = book.with(revision: try stored.revision.advanced())
    }

    func failReads(_ value: Bool) { readFails = value }
    func failReadsAfterConflict() { readFailsAfterConflict = true }
    func onSave(_ action: @escaping @Sendable () throws -> Void) { duringSave = action }
    func pauseSaves() { pauses = true }
    var hasPausedSave: Bool { !paused.isEmpty }
    func resumeSaves() {
        pauses = false
        paused.forEach { $0.resume() }
        paused = []
    }
}

private actor RecordingReminders: NativePurchaseReminderScheduler {
    private var accepts = false
    private(set) var calls: [[NativePurchaseReminderRequest]] = []

    func replace(_ requests: [NativePurchaseReminderRequest]) -> Bool {
        calls.append(requests)
        return accepts
    }

    func accept(_ value: Bool) { accepts = value }
}

@MainActor
private final class PurchaseProbeRecorder {
    var seen: NativePurchaseSession?
}

private struct PurchaseProbe: View {
    @Environment(\.nativePurchases) private var session
    let recorder: PurchaseProbeRecorder

    var body: some View {
        recorder.seen = session
        return Color.clear.frame(width: 1, height: 1)
    }
}

private struct TemporaryInbox {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    var inbox: NativeWalletInbox { .init(directory: folder.appendingPathComponent("wallet-inbox"), now: Date.init) }
    func dispose() { try? FileManager.default.removeItem(at: folder) }
}

@MainActor
@Suite("Native purchase session load, save, reminders, and Wallet inbox")
struct NativePurchaseSessionTests {
    let space = UUID()
    let instant = Date(timeIntervalSince1970: 1_792_000_000)

    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    private func entry(_ amount: String, space: UUID?, minute: Double = 0) -> NativeWalletInboxEntry {
        .init(
            amount: amount, currency: "EUR", merchant: "Cafe", card: "Card",
            capturedAt: instant.addingTimeInterval(minute * 60), timeZoneIdentifier: "Europe/Berlin", spaceID: space)
    }

    private func ledger() throws -> (book: LedgerBook, event: EntityID<LedgerEvent>) {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let account = try Account(metadata: metadata, name: "Bank", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: spaceID, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: eur("500"), date: FinancialDate(year: 2026, month: 10, day: 1))
        let money = try eur("80.00")
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: spaceID, id: component.id), unit: unit,
            amount: money.negated())
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 10, day: 10), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        let book = try LedgerBook(
            spaceID: spaceID, accounts: [account], units: [unit], openings: [opening], events: [event])
        return (book, event.id)
    }

    @Test("A read failure marks the session failed and refuses changes; the next good read clears it")
    func loadFailure() async throws {
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: nil, spaceID: space)
        #expect(await session.update { $0.settings.payPerHour = try eur("18.00") } == false)
        await store.failReads(true)
        await session.load()
        #expect(session.failed && !session.loaded)
        #expect(await session.update { $0.settings.payPerHour = try eur("18.00") } == false)
        #expect(await store.saves == 0)
        await store.failReads(false)
        await session.load()
        #expect(session.loaded && !session.failed)
    }

    @Test("A change saves the whole book with the next revision; an invalid change saves nothing")
    func update() async throws {
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: nil, spaceID: space)
        await session.load()
        #expect(await session.update { $0.settings.payPerHour = try eur("18.00") })
        #expect(session.book.revision == Revision(1))
        #expect(await store.stored.settings.payPerHour == (try eur("18.00")))
        #expect(!session.isSaving && !session.failed)
        let refused = await session.update { _ in throw DomainValidationError.invalidValue("synthetic change") }
        #expect(!refused)
        #expect(await store.saves == 1)
        #expect(session.book.revision == Revision(1))
    }

    @Test("A conflict reads the stored book again; when that read fails too, the session stays failed")
    func conflict() async throws {
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: nil, spaceID: space)
        await session.load()
        let other = NativePurchaseBook(settings: .init(smallPurchaseThreshold: try eur("10")))
        try await store.saveElsewhere(other)
        #expect(await session.update { $0.settings.payPerHour = try eur("18.00") } == false)
        #expect(session.book.settings.smallPurchaseThreshold == (try eur("10")))
        #expect(session.book.settings.payPerHour == nil)
        #expect(session.book.revision == Revision(1))
        #expect(session.failed && session.loaded && !session.isSaving)
        #expect(await session.update { $0.settings.payPerHour = try eur("18.00") })
        #expect(!session.failed)

        try await store.saveElsewhere(other)
        await store.failReadsAfterConflict()
        #expect(await session.update { $0.settings.payPerHour = try eur("20.00") } == false)
        #expect(session.failed)
        #expect(session.book.revision == Revision(2))
    }

    @Test("Reminders are replaced only when the plan changes, and again after the scheduler declined")
    func reschedule() async throws {
        let (ledger, event) = try ledger()
        let today = try FinancialDate(year: 2026, month: 10, day: 20)
        var wait = try NativePurchaseWait(
            name: "Headphones", price: eur("80.00"), startedAt: instant, tierDays: 0,
            timeZoneIdentifier: "Europe/Berlin")
        try wait.decide(.bought(event: event), desire: nil, at: instant)
        let store = MemoryPurchaseStore()
        try await store.saveElsewhere(NativePurchaseBook(waits: [wait]))
        let reminders = RecordingReminders()
        let session = NativePurchaseSession(store: store, inbox: nil, spaceID: space, reminders: reminders)
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        #expect(await reminders.calls.isEmpty)

        await session.load()
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        let declined = await reminders.calls
        try #require(declined.count == 2)
        let first = try #require(declined.first)
        #expect(declined[1] == first)
        #expect(first.map(\.id) == ["review.\(event.rawValue.uuidString.lowercased())"])
        #expect(first.map(\.day) == [try FinancialDate(year: 2026, month: 10, day: 24)])
        #expect(first.map(\.kind) == [.review])
        await reminders.accept(true)
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        #expect(await reminders.calls.count == 3)

        #expect(await session.update { $0.update(.init(event: event, answer: .worthIt)) })
        await session.reschedule(ledger: ledger, currency: nil, today: today)
        #expect(await reminders.calls.last == [])
    }

    @Test("Inbox payments of this book move into it; payments of another book stay in the inbox")
    func walletPayments() async throws {
        let files = TemporaryInbox()
        defer { files.dispose() }
        let mine = entry("5.00", space: space)
        let untagged = entry("6.00", space: nil)
        let elsewhere = entry("7.00", space: UUID())
        for value in [mine, untagged, elsewhere] { try files.inbox.append(value) }
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: files.inbox, spaceID: space)
        await session.receiveWalletPayments()
        #expect(try files.inbox.read().count == 3)
        #expect(await store.saves == 0)

        await session.load()
        await session.receiveWalletPayments()
        #expect(session.book.captures.map(\.amount) == [try eur("5.00"), try eur("6.00")])
        #expect(session.book.captures.allSatisfy { $0.state == .pending })
        #expect(try files.inbox.read() == [elsewhere])
        #expect(await store.saves == 1)

        await session.receiveWalletPayments()
        #expect(try files.inbox.read() == [elsewhere])
        #expect(await store.saves == 1)
    }

    @Test("A failed save leaves the payments in the inbox; a payment that arrives during the save stays")
    func walletSaveFailures() async throws {
        let files = TemporaryInbox()
        defer { files.dispose() }
        let first = entry("5.00", space: space)
        try files.inbox.append(first)
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: files.inbox, spaceID: space)
        await session.load()
        try await store.saveElsewhere(NativePurchaseBook())
        await session.receiveWalletPayments()
        #expect(session.book.captures.isEmpty)
        #expect(try files.inbox.read() == [first])

        let late = entry("9.00", space: space, minute: 5)
        let inbox = files.inbox
        await store.onSave { try inbox.append(late) }
        await session.receiveWalletPayments()
        #expect(session.book.captures.map(\.amount) == [try eur("5.00")])
        #expect(try files.inbox.read() == [late])
    }

    @Test("A payment stays in the inbox while another purchase save runs")
    func walletWaitsForARunningSave() async throws {
        let files = TemporaryInbox()
        defer { files.dispose() }
        let first = entry("5.00", space: space)
        try files.inbox.append(first)
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: files.inbox, spaceID: space)
        await session.load()
        await store.pauseSaves()
        let running = Task { await session.update { _ in } }
        while !(await store.hasPausedSave) { await Task.yield() }
        await session.receiveWalletPayments()
        #expect(try files.inbox.read() == [first])
        await store.resumeSaves()
        _ = await running.value
        await session.receiveWalletPayments()
        #expect(session.book.captures.map(\.amount) == [try eur("5.00")])
        #expect(try files.inbox.read().isEmpty)
    }

    @Test("A second purchase save and an inbox merge wait for the whole run of the first save")
    func aSecondSaveWaitsForTheWholeFirstSave() async throws {
        let files = TemporaryInbox()
        defer { files.dispose() }
        let payment = entry("5.00", space: space)
        try files.inbox.append(payment)
        let store = MemoryPurchaseStore()
        let session = NativePurchaseSession(store: store, inbox: files.inbox, spaceID: space)
        await session.load()
        await store.pauseSaves()
        let running = Task { await session.holdingSave { await session.update { _ in } } }
        while !(await store.hasPausedSave) { await Task.yield() }
        #expect(session.isSaving)
        var second = false
        let refused = await session.holdingSave {
            second = true
            return true
        }
        #expect(!refused)
        #expect(!second)
        await session.receiveWalletPayments()
        #expect(try files.inbox.read() == [payment])
        await store.resumeSaves()
        #expect(await running.value)
        #expect(!session.isSaving)
        #expect(await store.saves == 1)
    }

    @Test("A payment that the book already holds leaves the inbox without a second draft")
    func walletRepeat() async throws {
        let files = TemporaryInbox()
        defer { files.dispose() }
        let payment = entry("5.00", space: nil)
        let store = MemoryPurchaseStore()
        try await store.saveElsewhere(NativePurchaseBook(captures: [try payment.capture()]))
        try files.inbox.append(payment)
        let session = NativePurchaseSession(store: store, inbox: files.inbox, spaceID: space)
        await session.load()
        await session.receiveWalletPayments()
        #expect(session.book.captures.count == 1)
        #expect(try files.inbox.read().isEmpty)
    }

    @Test("Views under the modifier read the session; without it they read none")
    func environment() throws {
        let session = NativePurchaseSession(store: MemoryPurchaseStore(), inbox: nil, spaceID: space)
        #expect(EnvironmentValues().nativePurchases == nil)
        var values = EnvironmentValues()
        values.nativePurchases = session
        #expect(values.nativePurchases === session)

        let recorder = PurchaseProbeRecorder()
        _ = ImageRenderer(content: PurchaseProbe(recorder: recorder).nativePurchases(session)).cgImage
        #expect(recorder.seen === session)
        let plain = PurchaseProbeRecorder()
        _ = ImageRenderer(content: PurchaseProbe(recorder: plain)).cgImage
        #expect(plain.seen == nil)
    }
}
