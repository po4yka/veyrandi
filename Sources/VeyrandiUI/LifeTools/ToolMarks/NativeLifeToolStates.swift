#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeSheafDrawing {
        init(_ list: NativeShoppingList) {
            let count = list.items.count
            guard count > Self.most else {
                self.init(items: list.items.map { Item(id: $0.id, taken: $0.inBasket) })
                return
            }
            let taken = list.items.count(where: \.inBasket)
            let bundle = (taken * Self.most + (taken < count ? count - 1 : 0)) / count
            self.init(
                items: list.items.prefix(Self.most).enumerated().map {
                    Item(id: $1.id, taken: $0 < min(bundle, taken < count ? Self.most - 1 : Self.most))
                })
        }
    }

    extension NativeArchDrawing {
        init(_ dates: FinancialDateRange, today: FinancialDate, budget: Money?, remaining: Money?) {
            let days = dates.start.days(to: dates.end) + 1
            let passed = Double(dates.start.days(to: today)) + 0.5
            self.init(
                days: days, place: today < dates.start ? 0 : today > dates.end ? 1 : passed / Double(days),
                left: Self.share(of: budget, remaining: remaining))
        }

        private static func share(of budget: Money?, remaining: Money?) -> Double? {
            guard let budget, let remaining else { return nil }
            guard budget.amount.isPositive else { return remaining.amount.isNegative ? -1 : 0 }
            return min(max(NativeChartValue.plotted(remaining) / NativeChartValue.plotted(budget), -1), 1)
        }
    }

    extension NativeRosterDrawing {
        init(_ job: NativeJob, today: FinancialDate, calendar: Calendar) {
            let stretches = job.activeShifts.flatMap { shift -> [Stretch] in
                let details = shift.details
                let first = Self.rows - 1 - details.day.days(to: today)
                guard (0..<Self.rows).contains(first) else { return [] }
                let days =
                    calendar.dateComponents(
                        [.day], from: calendar.startOfDay(for: details.startedAt),
                        to: calendar.startOfDay(for: details.endedAt)
                    ).day ?? 0
                return (0...max(days, 0)).compactMap { day in
                    let start = day == 0 ? Self.clock(details.startedAt, calendar) : 0
                    let end = day == days ? Self.clock(details.endedAt, calendar) : 1
                    guard first + day < Self.rows, end > start else { return nil }
                    return Stretch(id: shift.id.rawValue, part: day, row: first + day, start: start, end: end)
                }
            }
            self.init(stretches: stretches.sorted { ($0.row, $0.start) < ($1.row, $1.start) })
        }

        private static func clock(_ date: Date, _ calendar: Calendar) -> Double {
            let time = calendar.dateComponents([.hour, .minute], from: date)
            return Double((time.hour ?? 0) * 60 + (time.minute ?? 0)) / 1440
        }

        static func hours(_ job: NativeJob, read: FinancialEngineRead, today: FinancialDate) -> ExactRational? {
            var week = job
            week.receipts = []
            week.shifts = job.activeShifts.filter { (0..<rows).contains($0.details.day.days(to: today)) }
            return NativeWorkRecords.summaryIfAvailable(week, read: read, cutoff: today)?.paidHours
        }
    }

    extension NativeLoopDrawing {
        init(_ habit: NativeHabit, days: [FinancialDate]) {
            self.init(
                slots: days.prefix(Self.most).reversed().map { day in
                    switch habit.outcome(on: day) {
                    case .avoided: Slot(day: day, state: .kept)
                    case .consumed: Slot(day: day, state: .broken)
                    case nil: Slot(day: day, state: .open)
                    }
                })
        }
    }

    struct NativeOwnedAge: Equatable {
        let days: Int
        let months: Int
        let rest: Double

        init?(since acquired: FinancialDate?, today: FinancialDate) {
            guard let acquired, acquired <= today else { return nil }
            let whole = (today.year - acquired.year) * 12 + today.month - acquired.month
            let day = today.day - acquired.day
            days = acquired.days(to: today)
            months = whole - (day < 0 ? 1 : 0)
            rest = min(Double(day < 0 ? day + 30 : day) / 31, 0.99)
        }

        init?(of item: NativeOwnedItem, in ledger: LedgerBook, today: FinancialDate) {
            self.init(since: Self.start(of: item, in: ledger), today: min(item.lastDay ?? today, today))
        }

        static func start(of item: NativeOwnedItem, in ledger: LedgerBook) -> FinancialDate? {
            item.acquired ?? NativeOwnedItems.purchase(item, ledger: ledger)?.day
        }
    }

    extension NativeRingsDrawing {
        init(_ age: NativeOwnedAge, ended: Bool = false) {
            let months = Double(age.months) + max(age.rest, 0)
            switch age.months {
            case ..<24: self.init(rings: months, year: 12, ended: ended)
            case ..<72: self.init(rings: months / 3, year: 4, ended: ended)
            default: self.init(rings: months / 12, year: 1, ended: ended)
            }
        }
    }
#endif
