#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Lumen lab day line variants (docs/design/lumen-elements-dayline.md)")
    struct LumenLabDayMathTests {
        private func days(_ spent: [Double], income: [Int: Double] = [:], today: Int? = nil) -> LumenLabDays {
            LumenLabDays(
                entries: spent.indices.map {
                    LumenLabDayEntry(spent: spent[$0], income: income[$0] ?? 0, kind: $0 % 4)
                },
                today: today)
        }

        @Test("The scale fits the next largest amount when one amount is more than twice it")
        func scale() {
            #expect(LumenLabDays.scale([]) == 0)
            #expect(LumenLabDays.scale([0, 0]) == 0)
            #expect(LumenLabDays.scale([40]) == 40)
            #expect(LumenLabDays.scale([10, 40, 71]) == 71)
            #expect(LumenLabDays.scale([10, 40, 80]) == 80)
            #expect(LumenLabDays.scale([10, 40, 81]) == 40)
        }

        @Test("A length has a floor, a limit of one, and no value for an amount of zero")
        func length() {
            #expect(LumenLabDays.length(0, scale: 50) == 0)
            #expect(LumenLabDays.length(10, scale: 0) == 0)
            #expect(LumenLabDays.length(1, scale: 50) == LumenLabDays.floor)
            #expect(LumenLabDays.length(25, scale: 50) == 0.5)
            #expect(LumenLabDays.length(940, scale: 50) == 1)
        }

        @Test("Only the day above the scale has a break")
        func breaks() {
            let large = LumenLabDayPreset.largeDay.days
            #expect((0..<large.reached).filter(large.breaks) == [11])
            #expect(large.hang(11) == 1)
            #expect(large.spentScale == 71)
            let usual = LumenLabDayPreset.usual.days
            #expect(!(0..<usual.reached).contains(where: usual.breaks))
            #expect(usual.hang(16) == 1)
        }

        @Test("A period of more days than the slot limit groups its days")
        func slots() {
            #expect(days(Array(repeating: 1, count: 30)).span == 1)
            #expect(days(Array(repeating: 1, count: 62)).slots.count == 62)
            let year = days(Array(repeating: 1, count: 365))
            #expect(year.span == 7)
            #expect(year.slots.count == 53)
            #expect(year.slots[0].spent == 7)
            #expect(year.slots[52].days == 364..<365)
            #expect(year.spent == 365)
            #expect(days(Array(repeating: 1, count: 1000)).span == 28)
            #expect(days(Array(repeating: 1, count: 4000)).slots.count <= LumenLabDays.slotLimit)
            #expect(days([]).slots.isEmpty)
        }

        @Test("A day after today adds no amount and no slot to the course")
        func future() {
            let line = days([10, 20, 30, 40], income: [3: 500], today: 1)
            #expect(line.spent == 30)
            #expect(line.income == 0)
            #expect(line.reached == 2)
            #expect(line.todaySlot == 1)
            #expect(line.course == [-10, -30])
            let closed = days([10, 20, 30, 40])
            #expect(closed.reached == 4)
            #expect(closed.todaySlot == nil)
            let week = days(Array(repeating: 1, count: 100), today: 9)
            #expect(week.reached == 2)
            #expect(week.slots[1].spent == 3)
            #expect(week.todaySlot == 1)
        }

        @Test("The mood follows the difference of the period")
        func mood() {
            #expect(LumenLabDayPreset.usual.days.mood == .surplus)
            #expect(LumenLabDayPreset.over.days.mood == .deficit)
            #expect(LumenLabDayPreset.empty.days.mood == .neutral)
            #expect(days([10], income: [0: 10]).mood == .neutral)
            #expect(!LumenLabDayPreset.empty.days.hasRecords)
            #expect(LumenLabDayPreset.firstDays.days.reached == 3)
        }

        @Test("The course is the running difference and its level keeps the side of zero")
        func course() {
            let line = days([10, 0, 30], income: [1: 100])
            #expect(line.course == [-10, 90, 60])
            #expect(line.courseRange == -10...90)
            #expect(line.level(90) == 0)
            #expect(line.level(-10) == 1)
            #expect(line.level(0) == 0.9)
            #expect(line.level(60) < line.level(0))
            #expect(days([0, 0]).level(0) == 1)
            let over = LumenLabDayPreset.over.days
            #expect(over.course.last == over.difference)
        }

        @Test("A selection goes to the nearest day with records to date")
        func nearest() {
            let line = days([10, 0, 0, 0, 20, 0, 30], today: 5)
            #expect(line.nearest(0) == 0)
            #expect(line.nearest(1) == 0)
            #expect(line.nearest(2) == 0)
            #expect(line.nearest(3) == 4)
            #expect(line.nearest(6) == 4)
            #expect(days([0, 0]).nearest(1) == nil)
            #expect(line.slot(at: 0) == 0)
            #expect(line.slot(at: 0.5) == 3)
            #expect(line.slot(at: 1) == 6)
        }

        @Test("A step moves one day with records and leaves the selection at the end")
        func step() {
            let line = days([10, 0, 20, 0, 30])
            #expect(line.step(from: nil, forward: false) == 4)
            #expect(line.step(from: 4, forward: false) == 2)
            #expect(line.step(from: 2, forward: false) == 0)
            #expect(line.step(from: 0, forward: false) == 0)
            #expect(line.step(from: 0, forward: true) == 2)
            #expect(line.step(from: 4, forward: true) == nil)
            #expect(line.step(from: nil, forward: true) == nil)
        }

        @Test("The weeks of the loom keep each day in its weekday column")
        func loom() {
            let month = LumenLabDayPreset.usual.days
            #expect(month.rows == 5)
            #expect(month.cell(0) == (0, 1))
            #expect(month.cell(6) == (1, 0))
            #expect(month.cell(29) == (4, 2))
            #expect(month.slot(atColumn: 0.2, row: 0.05) == 0)
            #expect(month.slot(atColumn: 0.05, row: 0.05) == 0)
            #expect(month.slot(atColumn: 0.05, row: 0.3) == 6)
            #expect(month.slot(atColumn: 0.99, row: 0.99) == 29)
            #expect(LumenLabDays(entries: Array(repeating: LumenLabDayEntry(), count: 31), lead: 6).rows == 6)
            #expect(LumenLabDayPreset.long.days.rows == nil)
            #expect(days(Array(repeating: 1, count: 60)).rows == nil)
        }

        @Test("The area of a knot follows the amount")
        func knot() {
            let line = days([0, 25, 100, 1])
            #expect(line.knot(0) == 0)
            #expect(line.knot(1) == 0.5)
            #expect(line.knot(2) == 1)
            #expect(line.knot(3) == LumenLabDays.floor)
        }

        @Test("A slot takes the kind with the largest spending")
        func kind() {
            let entries = [
                LumenLabDayEntry(spent: 10, kind: 2), LumenLabDayEntry(spent: 30, kind: 1),
                LumenLabDayEntry(spent: 25, kind: 2),
            ]
            let line = LumenLabDays(entries: entries + Array(repeating: LumenLabDayEntry(), count: 97))
            #expect(line.span == 7)
            #expect(line.slots[0].kind == 2)
            #expect(line.slots[1].kind == 0)
        }
    }
#endif
