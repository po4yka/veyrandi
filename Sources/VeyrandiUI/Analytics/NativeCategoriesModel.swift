#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    typealias NativeCategoryMembers = Set<EntityID<VeyrandiCore.Category>?>

    struct NativeCategoriesFigure {
        let standing: NativeAnalyticsSpendingStanding
        var time: FigureTime?
        var change: FigureTime?
        var changeSize: FigureTime?

        var money: Money? { OverviewPresentation.money(standing.current.amount) }
        var changeMoney: Money? { OverviewPresentation.money(standing.change) }
    }

    struct NativeCategoriesSheet {
        let total: NativeCategoriesFigure
        let groups: [NativeCategoriesFigure]
        let rows: [NativeCategoriesFigure]
        let percents: [ExactDecimal?]
        let largest: Int?
    }

    struct NativeCategoriesModel {
        struct Group {
            let category: NativeOverviewCategory
            let members: NativeCategoryMembers
            var key: NativeOverviewCategoryKey { category.selectionKey }
        }

        let categories: [NativeOverviewCategory]
        let groups: [Group]
        let timeline: NativeAnalyticsSpendingTimeline
        let cloth: LumenCloth?
        let peak: Double
        let chosenPeriod: FinancialDateRange?
        private let amounts: [NativeOverviewCategoryKey: [Double]]
        private let figures: FigureRenderer

        init(report: NativeAnalyticsReport, figures: FigureRenderer, chosenPeriod: FinancialDateRange? = nil) {
            self.chosenPeriod = chosenPeriod
            let timeline = report.timeline
            self.timeline = timeline
            let life = figures.measure { $0.expense(report.life) }?.categories
            let ranked = life.flatMap { figures.breakdown(report.categories, life: $0) }.flatMap { ranked in
                let rows = ranked.categories.map(\.category) + timeline.stopped
                let members: [NativeCategoryMembers?] = [nil] + rows.map { [$0.categoryID] }
                return Self.times(Self.standings(members, of: timeline, through: nil), in: figures).map { _ in ranked }
            }
            let figures = ranked == nil ? figures.inMoney : figures
            self.figures = figures
            categories = ranked?.categories.map(\.category) ?? report.categories
            let grouped =
                ranked?.groups.map(\.category)
                ?? NativeOverviewProjection.chartCategoriesIfAvailable(report.categories) ?? []
            let named = Set(grouped.filter { !$0.isOther }.map(\.categoryID))
            let rest = Set(categories.map(\.categoryID)).subtracting(named)
            let groups = grouped.map { Group(category: $0, members: $0.isOther ? rest : [$0.categoryID]) }
            self.groups = groups

            let days = timeline.current.daily(in: figures)
            let span = timeline.current.period.start.days(to: timeline.current.period.end) + 1
            let compared = Self.standings([nil], of: timeline, through: nil).first?.earlier
            let earlier =
                compared?.missingRates.isEmpty == true ? timeline.earlier?.daily(in: figures, over: span) : nil
            let none = [Double](repeating: 0, count: span)
            amounts = Dictionary(
                uniqueKeysWithValues: categories.map {
                    ($0.selectionKey, $0.complete ? days?[$0.categoryID] ?? none : [])
                })
            peak = amounts.values.joined().max() ?? 0
            guard let days, !groups.isEmpty, (groups.map(\.category) + categories).allSatisfy({ $0.percent != nil })
            else {
                cloth = nil
                return
            }
            cloth = LumenCloth(
                bands: groups.map { Self.sum(days, of: $0.members) ?? none },
                earlier: earlier.flatMap { Self.sum($0, of: Set($0.keys)) } ?? [],
                earlierBands: earlier.map { last in groups.map { Self.sum(last, of: $0.members) ?? [] } } ?? [])
        }

        var rows: [NativeOverviewCategory] { categories + timeline.stopped }
        var isSingle: Bool { categories.count == 1 }
        var firstDay: Int { cloth?.start ?? 0 }
        var lastDay: Int { timeline.current.period.start.days(to: timeline.current.period.end) }

        var shown: FinancialDateRange {
            let period = timeline.current.period
            do {
                return try .init(start: period.start.adding(days: firstDay), end: period.end)
            } catch {
                NativeFailureLog.record("category days", error)
                return period
            }
        }

        func group(_ key: NativeOverviewCategoryKey?) -> Int? {
            key.flatMap { key in groups.firstIndex { $0.key == key } }
        }

        func day(_ day: Int?, movedBy step: Int) -> Int? {
            let next = max((day ?? lastDay) + step, firstDay)
            return next >= lastDay ? nil : next
        }

        func daily(_ category: NativeOverviewCategory) -> [Double] {
            Array((amounts[category.selectionKey] ?? []).dropFirst(firstDay))
        }

        func sheet(through day: Int? = nil) -> NativeCategoriesSheet? {
            let members = [nil] + groups.map(\.members) + rows.map { [$0.categoryID] }
            let standings = Self.standings(members, of: timeline, through: day)
            let all = Self.times(standings, in: figures) ?? standings.map { NativeCategoriesFigure(standing: $0) }
            guard let total = all.first else { return nil }
            let own = Array(all.dropFirst(1 + groups.count))
            return NativeCategoriesSheet(
                total: total, groups: Array(all.dropFirst().prefix(groups.count)), rows: own,
                percents: day == nil ? categories.map(\.percent) : Self.percents(own.prefix(categories.count)),
                largest: Self.largest(own))
        }

        func totals(through days: [Int]) -> [NativeCategoriesFigure] {
            let standings = days.flatMap { Self.standings([nil], of: timeline, through: $0) }
            return Self.times(standings, in: figures) ?? standings.map { .init(standing: $0) }
        }

        private static func standings(
            _ members: [NativeCategoryMembers?], of timeline: NativeAnalyticsSpendingTimeline, through day: Int?
        ) -> [NativeAnalyticsSpendingStanding] {
            do {
                return try members.map { try timeline.standing(of: $0, through: day) }
            } catch {
                NativeFailureLog.record("category standing", error)
                return []
            }
        }

        private static func times(
            _ standings: [NativeAnalyticsSpendingStanding], in figures: FigureRenderer
        ) -> [NativeCategoriesFigure]? {
            guard figures.showsTime else { return nil }
            let entries = standings.map { standing in
                let hours = figures.measure { $0.expense(standing.current.life) }?.expense
                let amount = FigureEntry(
                    hours: hours, money: standing.current.amount?.value, as: .level,
                    estimated: standing.current.isEstimated)
                guard let earlier = standing.earlier, let change = standing.change?.value else { return [amount] }
                let before = figures.measure { $0.expense(earlier.life) }?.expense
                let moved = NativeLifeTime.difference(hours, before)
                let estimated = standing.changeEstimated
                return [
                    amount, FigureEntry(hours: moved, money: change, as: .change, estimated: estimated),
                    FigureEntry(hours: moved, money: change, as: .cost, estimated: estimated, phrase: true),
                ]
            }
            guard var times = figures.times(entries.flatMap(\.self)).map({ $0[...] }) else { return nil }
            return zip(standings, entries).map { standing, entries in
                let own = Array(times.prefix(entries.count))
                times = times.dropFirst(entries.count)
                return NativeCategoriesFigure(
                    standing: standing, time: own.first, change: own.count > 1 ? own[1] : nil,
                    changeSize: own.count > 2 ? own[2] : nil)
            }
        }

        private static func largest(_ rows: [NativeCategoriesFigure]) -> Int? {
            let changes = rows.compactMap { $0.change?.hours ?? $0.standing.change?.value }
            guard changes.count == rows.count, changes.count > 1 else { return nil }
            do {
                let sizes = try changes.map { $0.isNegative ? try $0.negated() : $0 }
                let first = try sizes.indices.dropFirst().reduce(0) { best, index in
                    try sizes[index].compared(to: sizes[best]) == .orderedDescending ? index : best
                }
                return sizes[first].isZero ? nil : first
            } catch {
                NativeFailureLog.record("category change", error)
                return nil
            }
        }

        private static func percents(_ rows: ArraySlice<NativeCategoriesFigure>) -> [ExactDecimal?] {
            let weights = rows.compactMap { $0.time?.hours ?? $0.standing.current.amount?.value }
            guard weights.count == rows.count else { return rows.map { _ in nil } }
            do {
                return try PercentageAllocation.allocate(weights, scale: 2) ?? rows.map { _ in nil }
            } catch {
                NativeFailureLog.record("category shares", error)
                return rows.map { _ in nil }
            }
        }

        private static func sum(
            _ days: [EntityID<VeyrandiCore.Category>?: [Double]], of members: NativeCategoryMembers
        ) -> [Double]? {
            days.filter { members.contains($0.key) }.values.reduce(nil) { total, line in
                total.map { zip($0, line).map(+) } ?? line
            }
        }
    }

    extension NativeAnalyticsSpendingTrails {
        fileprivate func daily(
            in figures: FigureRenderer, over span: Int = .max
        ) -> [EntityID<VeyrandiCore.Category>?: [Double]]? {
            let count = min(span, period.start.days(to: period.end) + 1)
            var result: [EntityID<VeyrandiCore.Category>?: [Double]] = [:]
            for trail in trails {
                var line = [Double](repeating: 0, count: count)
                for day in trail.days.prefix(while: { period.start.days(to: $0.date) < count }) {
                    let exact =
                        figures.showsTime
                        ? figures.measure { $0.expense(day.life) }?.expense : day.amount.value
                    guard let exact, let value = OverviewChartGeometry.number(exact) else { return nil }
                    line[period.start.days(to: day.date)] = value
                }
                result[trail.categoryID] = line
            }
            return result
        }
    }
#endif
