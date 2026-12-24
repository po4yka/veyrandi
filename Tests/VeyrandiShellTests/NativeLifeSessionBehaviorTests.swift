import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeLifeSessionBehaviorTests {
    @Test("A change saves the whole book with its revision")
    func updateSavesBook() async throws {
        let store = SessionLifeStore(book: .empty)
        let session = NativeLifeSession(store: store)
        #expect(!(await session.update { $0.plans = [] }))
        await session.load()
        #expect(session.book == .empty && session.failure == nil)
        let window = try weekend(budget: Money("150.00", currency: .eur))
        #expect(await session.update { $0.weekendWindows.append(window) })
        #expect(session.book?.weekendWindows == [window])
        #expect(session.book?.revision == 1)
        #expect(await store.stored.weekendWindows == [window])
        #expect(await store.expectedRevisions == [0])
        #expect(!session.isSaving)
    }

    @Test("A change that throws or makes the book invalid saves nothing")
    func invalidChangeSavesNothing() async throws {
        let store = SessionLifeStore(book: .empty)
        let session = NativeLifeSession(store: store)
        await session.load()
        #expect(!(await session.update { _ in throw DomainValidationError.invalidValue("controlled change") }))
        let negative = try weekend(budget: Money("-1.00", currency: .eur))
        #expect(!(await session.update { $0.weekendWindows.append(negative) }))
        #expect(session.book == .empty)
        #expect(await store.expectedRevisions.isEmpty)
        #expect(session.failure == nil)
    }

    @Test("A conflict reads the stored book again and keeps nothing of the change")
    func conflictReloadsBook() async throws {
        let store = SessionLifeStore(book: .empty)
        let session = NativeLifeSession(store: store)
        await session.load()
        let theirs = try weekend(budget: Money("80.00", currency: .usd))
        await store.replaceOutside(NativeLifeBook(weekendWindows: [theirs], revision: 4))
        let mine = try weekend(budget: Money("20.00", currency: .usd))
        #expect(!(await session.update { $0.weekendWindows.append(mine) }))
        #expect(session.failure == .conflict)
        #expect(session.book?.weekendWindows == [theirs])
        #expect(session.book?.revision == 4)
        #expect(await session.update { $0.weekendWindows.append(mine) })
        #expect(session.failure == nil)
        #expect(session.book?.weekendWindows == [theirs, mine])
        #expect(session.book?.revision == 5)
    }

    @Test("A failed save reports save; a failed reread after it reports load")
    func failedSaveAndReread() async throws {
        let store = SessionLifeStore(book: .empty)
        let session = NativeLifeSession(store: store)
        await session.load()
        await store.setFailure(save: true)
        let window = try weekend(budget: nil)
        #expect(!(await session.update { $0.weekendWindows.append(window) }))
        #expect(session.failure == .save)
        #expect(session.book == .empty)
        await store.setFailure(save: true, read: true)
        #expect(!(await session.update { $0.weekendWindows.append(window) }))
        #expect(session.failure == .load)
        #expect(session.book == .empty)
    }

    @Test("A read that is older than the shown book changes nothing")
    func lateReadKeepsNewerBook() async throws {
        let older = try NativeLifeBook(weekendWindows: [weekend(budget: nil)], revision: 1)
        let store = SessionLifeStore(book: older)
        let session = NativeLifeSession(store: store)
        await session.load()
        let newer = try NativeLifeBook(weekendWindows: [weekend(budget: nil)], revision: 2)
        await store.replaceOutside(newer)
        await session.load()
        #expect(session.book == newer)
        await store.replaceOutside(older)
        await session.load()
        #expect(session.book == newer && session.failure == nil)
    }

    @Test("A failed first read leaves no book")
    func failedLoad() async {
        let store = SessionLifeStore(book: .empty)
        await store.setFailure(read: true)
        let session = NativeLifeSession(store: store)
        await session.load()
        #expect(session.book == nil)
        #expect(session.failure == .load)
    }

    private func weekend(budget: Money?) throws -> NativeWeekendWindow {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        return NativeWeekendWindow(name: "Lake weekend", dates: try .init(start: day, end: day), budget: budget)
    }
}

private actor SessionLifeStore: NativeLifeBookStore {
    private(set) var stored: NativeLifeBook
    private(set) var expectedRevisions: [Int] = []
    private var failRead = false
    private var failSave = false
    init(book: NativeLifeBook) { stored = book }
    func setFailure(save: Bool = false, read: Bool = false) {
        failSave = save
        failRead = read
    }
    func replaceOutside(_ book: NativeLifeBook) { stored = book }
    func read() throws -> NativeLifeBook {
        if failRead { throw DomainValidationError.invalidState("controlled life read failure") }
        return stored
    }
    func save(_ book: NativeLifeBook, expectedRevision: Int) throws -> NativeLifeBook {
        if failSave { throw DomainValidationError.invalidState("controlled life save failure") }
        guard expectedRevision == stored.revision else { throw DomainValidationError.conflict }
        expectedRevisions.append(expectedRevision)
        stored = book.with(revision: expectedRevision + 1)
        return stored
    }
}
