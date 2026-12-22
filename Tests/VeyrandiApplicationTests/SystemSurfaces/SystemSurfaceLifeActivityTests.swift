import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct SystemSurfaceLifeActivityTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func list(_ name: String, at offset: TimeInterval, archived: Bool = false, basket: [Bool] = [])
        -> NativeShoppingList
    {
        NativeShoppingList(
            name: name, currency: .eur, items: basket.map { NativeShoppingItem(name: "Item", inBasket: $0) },
            archived: archived, createdAt: now.addingTimeInterval(offset))
    }

    private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 12, day: value) }

    @Test func shoppingShowsOnlyCounts() throws {
        let shop = list("Private name", at: 0, basket: [true, false, true])
        let book = NativeLifeBook(shoppingLists: [shop])
        let target = SystemSurfaceLifeActivityTarget(kind: .shopping, id: shop.id)
        let content = try #require(SystemSurfaceLifeActivity.content(target, in: book, today: day(5), now: now))
        #expect(content == .init(kind: .shopping, checked: 2, itemCount: 3, updatedAt: now))
        #expect(!String(describing: content).contains("Private name"))
    }

    @Test func anArchivedListEndsTheActivity() throws {
        let shop = list("Shop", at: 0, archived: true)
        let book = NativeLifeBook(shoppingLists: [shop])
        let target = SystemSurfaceLifeActivityTarget(kind: .shopping, id: shop.id)
        #expect(SystemSurfaceLifeActivity.content(target, in: book, today: try day(5), now: now) == nil)
    }

    @Test func weekendShowsDatesWithOrWithoutABudgetAndEndsAfterTheLastDay() throws {
        let dates = try FinancialDateRange(start: day(5), end: day(6))
        let window = NativeWeekendWindow(name: "Private weekend", dates: dates)
        let book = NativeLifeBook(weekendWindows: [window])
        let target = SystemSurfaceLifeActivityTarget(kind: .weekend, id: window.id)
        let content = try #require(SystemSurfaceLifeActivity.content(target, in: book, today: day(6), now: now))
        #expect(content == .init(kind: .weekend, dates: dates, updatedAt: now))
        #expect(SystemSurfaceLifeActivity.content(target, in: book, today: try day(7), now: now) == nil)
    }

    @Test func theActiveListIsTheNewestOpenOne() {
        let old = list("Old", at: 0)
        let newest = list("Newest", at: 20)
        let archived = list("Archived", at: 30, archived: true)
        let book = NativeLifeBook(shoppingLists: [old, archived, newest])
        #expect(SystemSurfaceLifeActivity.activeShoppingList(in: book)?.id == newest.id)
        #expect(SystemSurfaceLifeActivity.activeShoppingList(in: .empty) == nil)
    }
}
