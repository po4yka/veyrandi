import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Day line math (docs/design/lumen-elements-dayline.md)")
struct LumenDayLineMathTests {
    static func entries(_ spent: [Double], income: [Int: Double] = [:]) -> [LumenDayEntry] {
        spent.indices.map { day in
            LumenDayEntry(
                spent: spent[day], income: income[day] ?? 0, kinds: [day % 3: spent[day]],
                records: spent[day] > 0 || income[day] != nil ? 1 : 0)
        }
    }

    static func line(_ spent: [Double], income: [Int: Double] = [:], today: Int? = nil, lead: Int = 0) -> LumenDayLine {
        LumenDayLine(entries: entries(spent, income: income), today: today ?? spent.count - 1, lead: lead)
    }

    @Test("The scale fits the next largest amount when one amount is more than two times that amount")
    func scale() {
        #expect(LumenDayLine.scale([10, 20, 30]) == 30)
        #expect(LumenDayLine.scale([10, 20, 100]) == 20)
        #expect(LumenDayLine.scale([10, 40, 80]) == 80)
        #expect(LumenDayLine.scale([50]) == 50)
        #expect(LumenDayLine.scale([0, 0]) == 0)
    }

    @Test("An amount above zero has a visible length, and no length is above the full length")
    func length() {
        #expect(LumenDayLine.length(1, scale: 100) == LumenDayLine.floor)
        #expect(LumenDayLine.length(50, scale: 100) == 0.5)
        #expect(LumenDayLine.length(200, scale: 100) == 1)
        #expect(LumenDayLine.length(0, scale: 100) == 0)
        #expect(LumenDayLine.length(10, scale: 0) == 0)
    }

    @Test("Only the day above the scale has the break mark")
    func breaks() {
        let line = Self.line([10, 20, 100], income: [0: 500])
        #expect(line.breaks(2))
        #expect(!line.breaks(1))
        #expect(line.hang(2) == 1)
        #expect(line.hang(1) == 1)
        #expect(line.hang(0) == 0.5)
        #expect(line.rise(0) == 1)
        #expect(line.rise(1) == 0)
    }

    @Test("A period of 62 days or less has one slot for each day")
    func daySlots() {
        let line = Self.line(Array(repeating: 5, count: 30), today: 23)
        #expect(line.slots.count == 30)
        #expect(line.slots.allSatisfy { $0.days.count == 1 })
        #expect(line.reached == 24)
        #expect(line.todaySlot == 23)
        #expect(line.past == 0.8)
        #expect(!line.weeks)
        #expect(Self.line(Array(repeating: 5, count: 62)).slots.count == 62)
    }

    @Test("A day after today has no amount and no record")
    func future() {
        let line = Self.line([5, 0, 7, 9], today: 1)
        #expect(line.slots[2].spent == 0)
        #expect(line.slots[2].records == 0)
        #expect(line.marked == 1)
        #expect(line.nearest(3) == 0)
        let later = Self.line([5, 6], today: -3)
        #expect(later.reached == 0)
        #expect(later.past == 0)
        #expect(!later.hasRecords)
        #expect(later.todaySlot == nil)
        let earlier = Self.line([5, 6], today: 40)
        #expect(earlier.reached == 2)
        #expect(earlier.past == 1)
        #expect(earlier.todaySlot == nil)
    }

    @Test("A longer period has one slot for each calendar week")
    func weekSlots() {
        let line = Self.line(Array(repeating: 1, count: 100), lead: 3)
        #expect(line.weeks)
        #expect(line.slots.first?.days == 0..<4)
        #expect(line.slots[1].days == 4..<11)
        #expect(line.slots.last?.days.upperBound == 100)
        #expect(line.slots.count == 15)
        #expect(line.slots[1].spent == 7)
        #expect(line.slots[1].records == 7)
        #expect(Self.line(Array(repeating: 1, count: 63)).slots.first?.days == 0..<7)
        #expect(line.slot(containing: 4) == 1)
        #expect(line.slot(containing: 100) == nil)
    }

    @Test("The kind of a slot is the category with the largest expense")
    func kind() {
        var entries = Array(repeating: LumenDayEntry(), count: 70)
        entries[0] = LumenDayEntry(spent: 30, kinds: [0: 10, 1: 20], records: 2)
        entries[1] = LumenDayEntry(spent: 25, kinds: [0: 25], records: 1)
        entries[2] = LumenDayEntry(spent: -5, kinds: [1: -5], records: 1)
        let line = LumenDayLine(entries: entries, today: 69)
        #expect(line.slots[0].kind == 0)
        #expect(line.slots[0].spent == 50)
        #expect(
            LumenDayLine(entries: [LumenDayEntry(spent: -5, kinds: [1: -5], records: 1)], today: 0).slots[0].spent == 0)
        #expect(
            LumenDayLine(entries: [LumenDayEntry(spent: -5, kinds: [1: -5], records: 1)], today: 0).slots[0].kind == nil
        )
    }

    @Test("A slot with a day that has no total has no amount and is not complete")
    func incomplete() {
        var entries = Self.entries([10, 20, 100])
        entries[2].complete = false
        let line = LumenDayLine(entries: entries, today: 2)
        #expect(!line.slots[2].complete)
        #expect(line.slots[2].spent == 0)
        #expect(line.slots[2].kind == nil)
        #expect(line.slots[2].records == 1)
        #expect(line.spentScale == 20)
        #expect(line.hang(2) == 0)
    }

    @Test("A tap selects the nearest slot with records, and the earlier one at an equal distance")
    func nearest() {
        let line = Self.line([0, 0, 5, 0, 0, 0, 0, 0, 0, 5, 0])
        #expect(line.nearest(5) == 2)
        #expect(Self.line([0, 0, 5, 0, 0, 0, 0, 0, 5]).nearest(5) == 2)
        #expect(line.nearest(6) == 9)
        #expect(line.nearest(0) == 2)
        #expect(line.nearest(10) == 9)
        #expect(Self.line([0, 0, 0]).nearest(1) == nil)
        #expect(line.slot(at: 0) == 0)
        #expect(line.slot(at: 0.5) == 5)
        #expect(line.slot(at: 1) == 10)
        #expect(line.slot(at: -0.2) == 0)
    }

    @Test("The adjustable action moves through the slots with records and stops at each end")
    func step() {
        let line = Self.line([0, 0, 5, 0, 0, 0, 0, 0, 0, 5, 0])
        #expect(line.step(from: nil, forward: true) == 2)
        #expect(line.step(from: nil, forward: false) == 9)
        #expect(line.step(from: 2, forward: true) == 9)
        #expect(line.step(from: 9, forward: true) == 9)
        #expect(line.step(from: 9, forward: false) == 2)
        #expect(line.step(from: 2, forward: false) == 2)
        #expect(Self.line([0, 0]).step(from: nil, forward: true) == nil)
    }

    @Test("The period is the month, or a date range with two ends of 366 days or less")
    func period() throws {
        let month = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 30))
        var query = NativeTransactionQuery()
        #expect(NativeTransactionDayLine.period(query: query, month: month) == month)
        #expect(NativeTransactionDayLine.period(query: query, month: nil) == nil)
        query.day = try FinancialDate(year: 2026, month: 9, day: 17)
        #expect(NativeTransactionDayLine.period(query: query, month: month) == month)
        query.start = try FinancialDate(year: 2026, month: 1, day: 1)
        #expect(NativeTransactionDayLine.period(query: query, month: month) == nil)
        query.end = try FinancialDate(year: 2026, month: 12, day: 31)
        #expect(NativeTransactionDayLine.period(query: query, month: month)?.start == query.start)
        query.end = try FinancialDate(year: 2027, month: 1, day: 1)
        #expect(NativeTransactionDayLine.period(query: query, month: month)?.end == query.end)
        query.end = try FinancialDate(year: 2027, month: 1, day: 2)
        #expect(NativeTransactionDayLine.period(query: query, month: month) == nil)
        query = NativeTransactionQuery()
        query.state = .planned
        #expect(NativeTransactionDayLine.period(query: query, month: month) == nil)
        query.state = .draft
        #expect(NativeTransactionDayLine.period(query: query, month: month) == nil)
        query.state = .future
        #expect(NativeTransactionDayLine.period(query: query, month: month) == nil)
        query.state = .recorded
        #expect(NativeTransactionDayLine.period(query: query, month: month) == month)
    }
}
