#if os(iOS)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit
    import VeyrandiCore
    import VeyrandiPresentation

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @MainActor
    struct NativeLifeToolStatesTests {
        private let instant = Date(timeIntervalSince1970: 1_798_000_000)

        private func day(_ value: Int, month: Int = 12, year: Int = 2026) throws -> FinancialDate {
            try FinancialDate(year: year, month: month, day: value)
        }

        private func euro(_ value: Int64) -> Money { Money(ExactDecimal(integer: value), currency: .eur) }

        private var calendar: Calendar {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            return calendar
        }

        private func hour(_ hour: Int, of day: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
        }

        @Test func eachItemHasItsOwnThread() {
            let items = [
                NativeShoppingItem(name: "Milk", inBasket: true), NativeShoppingItem(name: "Bread"),
            ]
            let drawing = NativeSheafDrawing(
                NativeShoppingList(name: "Shop", currency: .eur, items: items, createdAt: instant))
            #expect(drawing.items.map(\.id) == items.map(\.id))
            #expect(drawing.items.map(\.taken) == [true, false])
        }

        @Test(arguments: [(0, 0), (1, 1), (20, 7), (39, 13), (40, 14)])
        func aLongListKeepsItsProportion(taken: Int, threads: Int) {
            let items = (0..<40).map { NativeShoppingItem(name: "Item \($0)", inBasket: $0 < taken) }
            let drawing = NativeSheafDrawing(
                NativeShoppingList(name: "Shop", currency: .eur, items: items, createdAt: instant))
            #expect(drawing.items.count == NativeSheafDrawing.most)
            #expect(drawing.items.count(where: \.taken) == threads)
        }

        @Test func theArchFollowsTheDayAndTheBudgetLeft() throws {
            let dates = try FinancialDateRange(start: day(19), end: day(20))
            func drawing(_ today: Int, budget: Int64?, left: Int64?) throws -> NativeArchDrawing {
                NativeArchDrawing(
                    dates, today: try day(today), budget: budget.map(euro), remaining: left.map(euro))
            }
            #expect(try drawing(18, budget: 200, left: 200) == .init(days: 2, place: 0, left: 1))
            #expect(try drawing(19, budget: 200, left: 50) == .init(days: 2, place: 0.25, left: 0.25))
            #expect(try drawing(21, budget: 200, left: 0) == .init(days: 2, place: 1, left: 0))
            #expect(try drawing(20, budget: 200, left: -900) == .init(days: 2, place: 0.75, left: -1))
            #expect(try drawing(20, budget: 0, left: -5).left == -1)
            #expect(try drawing(20, budget: nil, left: nil).left == nil)
            #expect(try drawing(20, budget: 200, left: nil).left == nil)
        }

        @Test func aNightShiftContinuesOnTheNextDayAndAnEarlierShiftIsOut() throws {
            func shift(_ day: Int, _ start: Int, _ end: Int, endDay: Int? = nil) throws -> NativeShift {
                NativeShift(
                    details: .init(
                        day: try self.day(day), startedAt: try hour(start, of: day),
                        endedAt: try hour(end, of: endDay ?? day)))
            }
            let night = try shift(22, 18, 6, endDay: 23)
            let edge = try shift(16, 18, 6, endDay: 17)
            let old = try shift(15, 9, 17)
            var removed = try shift(21, 9, 17)
            removed.removedAt = instant
            let job = NativeJob(name: "Cafe", currency: .eur, shifts: [night, edge, old, removed], createdAt: instant)
            let drawing = NativeRosterDrawing(job, today: try day(23), calendar: calendar)
            #expect(
                drawing.stretches == [
                    .init(id: night.id.rawValue, part: 0, row: 5, start: 0.75, end: 1),
                    .init(id: night.id.rawValue, part: 1, row: 6, start: 0, end: 0.25),
                ])
        }

        @Test func theThreadStartsWithTheOldestSlot() throws {
            let days = try [23, 22, 21].map { try day($0) }
            let habit = NativeHabit(
                name: "Coffee", schedule: .daily(every: 1), starts: days[2], currency: .eur,
                occurrences: [
                    .init(slot: days[2], outcome: .avoided(estimate: nil)),
                    .init(slot: days[1], outcome: .consumed(actual: nil)),
                ], createdAt: instant)
            #expect(
                NativeLoopDrawing(habit, days: days).slots == [
                    .init(day: days[2], state: .kept), .init(day: days[1], state: .broken),
                    .init(day: days[0], state: .open),
                ])
        }

        @Test func theAgeCountsWholeMonthsAndHasNoValueWithoutAPastDate() throws {
            let today = try day(23)
            #expect(NativeOwnedAge(since: nil, today: today) == nil)
            #expect(NativeOwnedAge(since: try day(24), today: today) == nil)
            #expect(NativeOwnedAge(since: today, today: today)?.days == 0)
            #expect(NativeOwnedAge(since: try day(24, month: 11), today: today)?.months == 0)
            #expect(NativeOwnedAge(since: try day(23, month: 11), today: today)?.months == 1)
            #expect(NativeOwnedAge(since: try day(30, month: 11, year: 2024), today: today)?.months == 24)
            let old = try #require(NativeOwnedAge(since: try day(23, year: 2018), today: today))
            #expect(NativeRingsDrawing(old) == .init(rings: 8, year: 1))
        }

        @Test func theAgeStartsAtTheAcquiredDateAndWithoutItAtTheLinkedPurchase() throws {
            let space = SpaceID()
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let account = try Account(metadata: metadata, name: "Checking", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: .expense, amount: euro(60))
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: euro(60).negated())
            let event = try LedgerEvent(
                metadata: metadata, dates: .init(financialDate: try day(19, month: 7), recordedAt: instant),
                content: .init(components: [component], movements: [movement]))
            let ledger = try LedgerBook(spaceID: space, accounts: [account], units: [unit], events: [event])
            var item = NativeOwnedItem(name: "Kettle", createdAt: instant)
            #expect(NativeOwnedAge.start(of: item, in: ledger) == nil)
            item.purchase = .init(event: event.id, component: component.id)
            #expect(NativeOwnedAge.start(of: item, in: ledger) == (try day(19, month: 7)))
            item.acquired = try day(1, month: 8)
            #expect(NativeOwnedAge.start(of: item, in: ledger) == (try day(1, month: 8)))
            let today = try day(23)
            let whole = NativeOwnedAge(since: item.acquired, today: today)
            #expect(NativeOwnedAge(of: item, in: ledger, today: today) == whole)
            item.lastDay = try day(5, month: 9)
            #expect(NativeOwnedAge(of: item, in: ledger, today: today)?.months == 1)
            #expect(NativeOwnedAge(of: item, in: ledger, today: today)?.days == 35)
            item.lastDay = try day(24)
            #expect(NativeOwnedAge(of: item, in: ledger, today: today) == whole)
            item.lastDay = try day(31, month: 7)
            #expect(NativeOwnedAge(of: item, in: ledger, today: today) == nil)
        }

        @Test func onlyANewOrAChangedToolHasAnEarlierState() {
            let known = UUID()
            let added = UUID()
            let sheaf = NativeSheafDrawing(items: [.init(id: known, taken: true)])
            let memory = NativeLifeToolMemory()
            #expect(memory.last(known, now: sheaf) == sheaf)
            memory.open([known])
            #expect(memory.last(known, now: sheaf) == sheaf)
            #expect(memory.last(added, now: sheaf) == .blank)
            memory.keep(added, sheaf)
            memory.open([])
            #expect(memory.last(added, now: NativeSheafDrawing.blank) == sheaf)
            #expect(memory.last(known, now: sheaf) == sheaf)
        }

        private func row(_ name: String, id: UUID, hidden: Bool) throws -> Data {
            let list = NativeShoppingList(id: id, name: name, currency: .eur, createdAt: instant)
            let renderer = ImageRenderer(
                content: NativeShoppingToolRow(list: list, memory: NativeLifeToolMemory())
                    .frame(width: 360)
                    .environment(\.locale, Locale(identifier: "en_US"))
                    .environment(\.amountsHidden, hidden))
            return try #require(renderer.uiImage?.pngData())
        }

        @Test("A tool row shows each digit of its name as a dot while amounts are hidden")
        func aHiddenRowMasksTheDigitsOfItsName() throws {
            let id = UUID()
            #expect(try row("Groceries 2024", id: id, hidden: true) == row("Groceries ••••", id: id, hidden: true))
            #expect(try row("Groceries 2024", id: id, hidden: false) != row("Groceries ••••", id: id, hidden: false))
        }

        private func importedRow(note: String, hidden: Bool) throws -> Data {
            let row = NativeImportRow(
                id: "1", state: .ready, date: nil, amount: nil, isIncome: false, purpose: .expense, account: nil,
                transfer: nil, category: nil, counterparty: nil, note: note, repeatNotRecognized: false)
            let locale = Locale(identifier: "en_US")
            let renderer = ImageRenderer(
                content: NativeBankImportRowView(
                    row: row, accountName: "Everyday", hidden: hidden, locale: locale, included: nil
                )
                .frame(width: 360)
                .environment(\.locale, locale))
            return try #require(renderer.uiImage?.pngData())
        }

        @Test("An imported row shows no note while amounts are hidden")
        func aHiddenImportedRowShowsNoNote() throws {
            let note = "Call the dentist"
            #expect(try importedRow(note: note, hidden: true) == importedRow(note: "", hidden: true))
            #expect(try importedRow(note: note, hidden: false) != importedRow(note: "", hidden: false))
        }

        @Test func aStateChangedWithoutMotionIsNotPlayedLater() {
            let id = UUID()
            let memory = NativeLifeToolMemory()
            memory.open([])
            memory.keep(id, NativeSheafDrawing.blank)
            memory.settle(id)
            let sheaf = NativeSheafDrawing(items: [.init(id: id, taken: true)])
            #expect(memory.last(id, now: sheaf) == sheaf)
        }
    }
#endif
