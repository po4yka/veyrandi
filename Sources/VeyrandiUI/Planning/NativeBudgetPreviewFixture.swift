#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic data for the budget chart previews. One EUR account opens on 1 August 2026 with EUR 5000.00. The
    /// budget "Food" repeats monthly from 1 September 2026 with two periods, 1 to 30 September and 1 to 31 October,
    /// and a limit given by each preview. Today is 24 September 2026 unless a preview says otherwise. The fixture is
    /// shared by the previews of the pace chart, the days list, the period stepper, and the bar, so it exists in
    /// debug builds only.
    ///
    /// - Under the limit: limit EUR 400.00, spending EUR 48.30 on 2 September and EUR 18.50 on 3 September. The
    ///   total is EUR 66.80, with EUR 333.20 left.
    /// - Over the limit: limit EUR 400.00, spending EUR 300.00 on 2 September and EUR 207.72 on 10 September. The
    ///   total is EUR 507.72, which is EUR 107.72 over, and the line crosses the limit on 10 September.
    /// - Ahead of even pace: limit EUR 400.00, spending EUR 200.00 on 2 September and EUR 150.00 on 20 September.
    ///   The total is EUR 350.00, EUR 30.00 above the even pace of EUR 320.00 on 24 September.
    /// - Main budget card: `lead`, optionally with a monthly planned payment due on the 5th.
    /// - Past period: the first scenario read on 5 October 2026 for the September period.
    /// - Unavailable: a budget in the trash, which has no calculation.
    /// - Bars: EUR 243.10 of EUR 250.00 (EUR 6.90 left), EUR 168.40 of EUR 120.00 (EUR 48.40 over), nothing spent
    ///   of EUR 250.00, and EUR 180.00 of EUR 250.00 in the category Groceries (EUR 70.00 left).
    /// - Stepper: four monthly periods, September to December 2026, with today on 10 November 2026.
    enum NativeBudgetPreviewFixture {
        static let space = SpaceID()
        static let instant = Date(timeIntervalSince1970: 1_790_208_000)

        struct Expense {
            let amount: String
            let month: Int
            let day: Int
        }

        static let underTheLimit = [
            Expense(amount: "48.30", month: 9, day: 2), Expense(amount: "18.50", month: 9, day: 3),
        ]
        static let overTheLimit = [
            Expense(amount: "300.00", month: 9, day: 2), Expense(amount: "207.72", month: 9, day: 10),
        ]
        static let aheadOfPace = [
            Expense(amount: "200.00", month: 9, day: 2), Expense(amount: "150.00", month: 9, day: 20),
        ]

        static func day(_ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: 2026, month: month, day: day)
        }

        /// The pace of the period that starts on the first of `periodMonth`, read on `today`. A budget in the trash
        /// has no calculation, so its pace is unavailable.
        static func pace(
            limit: String?, expenses: [Expense], periodMonth: Int = 9, today: (month: Int, day: Int) = (9, 24),
            inactive: Bool = false
        ) -> NativeBudgetPace? {
            guard let built = try? book(limit: limit, expenses: expenses, inactive: inactive),
                let cutoff = try? day(today.month, today.day),
                let start = try? day(periodMonth, 1),
                let period = built.plan.periods.first(where: { $0.definition.dates.start == start })
            else { return nil }
            return try? NativeBudgetPace.make(plan: built.plan, period: period, read: built.read, today: cutoff)
        }

        /// The bar of the September period for one expense of `spent` on 5 September, read on 24 September. A
        /// `category` budget selects the category Groceries and files the expense under it.
        static func bar(
            limit: String?, spent: String?, category: Bool = false, inactive: Bool = false
        ) -> NativeBudgetBarShares? {
            let expenses = spent.map { [Expense(amount: $0, month: 9, day: 5)] } ?? []
            guard let built = try? book(limit: limit, expenses: expenses, category: category, inactive: inactive),
                let cutoff = try? day(9, 24),
                let start = try? day(9, 1),
                let period = built.plan.periods.first(where: { $0.definition.dates.start == start }),
                let evaluation = try? NativeBudgetAnalysis.evaluate(built.plan, read: built.read, cutoff: cutoff)
            else { return nil }
            return NativeBudgetBarShares.make(
                plan: built.plan, calculation: evaluation.calculation.value?.first { $0.period == period.id },
                catalog: built.read.ledger.catalog)
        }

        /// The main budget card of the September period, read on 24 September: the lead, its plan, and its bar.
        /// `planned` adds a monthly payment due on the 5th, in EUR or in another currency; EUR 400.00 with no
        /// planned payment gives an even pace of EUR 320.00 on 24 September, and a planned EUR 100.00 gives
        /// EUR 340.00. A payment in USD has no rate, so the pace is unknown.
        static func lead(
            limit: String = "400", expenses: [Expense], planned: (amount: String, currency: Currency)? = nil
        ) -> (lead: NativePlanningLead, plan: BudgetPlan, shares: NativeBudgetBarShares?)? {
            guard let built = try? book(limit: limit, expenses: expenses, planned: planned),
                let today = try? day(9, 24),
                let start = try? day(9, 1),
                let period = built.plan.periods.first(where: { $0.definition.dates.start == start }),
                let lead = NativePlanningLead.make(read: built.read, today: today),
                let evaluation = try? NativeBudgetAnalysis.evaluate(built.plan, read: built.read, cutoff: today)
            else { return nil }
            let shares = NativeBudgetBarShares.make(
                plan: built.plan, calculation: evaluation.calculation.value?.first { $0.period == period.id },
                catalog: built.read.ledger.catalog)
            return (lead, built.plan, shares)
        }

        /// A budget with four monthly periods, September to December 2026, for the period stepper.
        static func plan() -> BudgetPlan? {
            guard let metadata = try? RecordMetadata(spaceID: space, createdAt: instant),
                let definition = try? BudgetDefinition(name: "Food", mode: .expenseLimit, currency: .eur),
                let schedule = try? BudgetSchedule(
                    anchor: day(9, 1), cycle: .months(1), horizon: .init(start: day(9, 1), end: day(12, 31)),
                    limit: Money("400", currency: .eur), rollover: BudgetRollover())
            else { return nil }
            return try? BudgetPlan.make(budget: Budget(metadata: metadata, definition: definition), schedule: schedule)
        }

        private static func book(
            limit: String?, expenses: [Expense], category: Bool = false, inactive: Bool = false,
            planned: (amount: String, currency: Currency)? = nil
        ) throws -> (plan: BudgetPlan, read: FinancialEngineRead) {
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let removal = instant.addingTimeInterval(100)
            let budgetMetadata =
                inactive
                ? try RecordMetadata(
                    spaceID: space, createdAt: instant, updatedAt: removal, state: .trashed(removedAt: removal))
                : metadata
            let account = try Account(metadata: metadata, name: "Bank", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
            let groceries = try VeyrandiCore.Category(
                metadata: metadata, name: "Groceries", applicability: .expense,
                color: .groceries)
            let budget = Budget(
                metadata: budgetMetadata, definition: try .init(name: "Food", mode: .expenseLimit, currency: .eur))
            let schedule = try BudgetSchedule(
                anchor: day(9, 1), cycle: .months(1), horizon: .init(start: day(9, 1), end: day(10, 31)),
                limit: limit.map { try Money($0, currency: .eur) }, rollover: BudgetRollover())
            let made = try BudgetPlan.make(budget: budget, schedule: schedule)
            var rules: [BudgetRule] = []
            if category {
                rules.append(
                    try BudgetRule(
                        metadata: metadata, budget: .init(spaceID: space, id: budget.id), rank: 0,
                        selection: .init(categories: [.init(spaceID: space, id: groceries.id)])))
            }
            let plan = try BudgetPlan(budget: budget, schedule: schedule, periods: made.periods, rules: rules)
            let events = try expenses.map {
                try event($0, metadata: metadata, unit: unit, category: category ? groceries : nil)
            }
            let opening = try AccountOpening(
                metadata: metadata, unit: unit, amount: Money("5000", currency: .eur), date: day(8, 1))
            let (units, payments) = try plannedPayments(planned, account: account, unit: unit, metadata: metadata)
            let ledger = try LedgerBook(
                spaceID: space, accounts: [account], units: units, openings: [opening], events: events,
                catalog: .init(categories: [groceries]), planning: .init(budgets: [plan], repeatingPayments: payments))
            let read = try FinancialEngineRead(
                ledger: ledger,
                basis: .init(
                    spaceID: space, principal: EntityID<LocalIdentity>(), storeID: UUID(),
                    storeGeneration: ledger.generation, accessRevision: .init(spaceID: space, generation: .initial)))
            return (plan, read)
        }

        /// The units of the book and its planned payments. A payment in another currency gets a unit of its own.
        private static func plannedPayments(
            _ planned: (amount: String, currency: Currency)?, account: Account, unit: AccountUnit,
            metadata: RecordMetadata
        ) throws -> ([AccountUnit], [RepeatingPaymentPlan]) {
            guard let planned else { return ([unit], []) }
            let payer =
                planned.currency == .eur
                ? unit
                : try AccountUnit(
                    metadata: metadata, account: .init(spaceID: space, id: account.id), currency: planned.currency)
            let units = payer.id == unit.id ? [unit] : [unit, payer]
            let amount = try Money(planned.amount, currency: planned.currency)
            return (units, [try payment(amount, unit: payer, metadata: metadata)])
        }

        /// A monthly payment of `amount`, due on the 5th from 1 September 2026.
        private static func payment(
            _ amount: Money, unit: AccountUnit, metadata: RecordMetadata
        ) throws -> RepeatingPaymentPlan {
            let start = try day(9, 1)
            let terms = try RecurrenceTerms(
                metadata: metadata, effective: .init(start: start, end: start.adding(days: 365)),
                settings: .init(
                    schedule: .monthly(every: 1, day: 5), clock: .init(timeZoneIdentifier: "Europe/Berlin")))
            let rule = try RecurrenceRule(
                metadata: metadata, name: "Rent", terms: [.init(spaceID: space, id: terms.id)])
            return try RepeatingPaymentPlan(
                payment: .init(metadata: metadata, rule: .init(spaceID: space, id: rule.id)), rule: rule,
                terms: [
                    .init(
                        recurrence: .init(terms: terms, anchor: start), amount: amount, isEstimate: false,
                        account: .init(spaceID: space, id: unit.id), category: nil, note: nil)
                ])
        }

        private static func event(
            _ expense: Expense, metadata: RecordMetadata, unit: AccountUnit, category: VeyrandiCore.Category?
        ) throws -> LedgerEvent {
            let money = try Money(expense.amount, currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let movement = try AccountMovement(
                metadata: metadata, component: reference, unit: unit, amount: money.negated())
            let split = try category.map { group in
                try ClassificationSplit(
                    metadata: metadata, component: reference, amount: money,
                    category: .init(spaceID: space, id: group.id))
            }
            return try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: day(expense.month, expense.day), recordedAt: instant),
                content: .init(
                    components: [component], movements: [movement], classifications: split.map { [$0] } ?? []))
        }
    }
#endif
