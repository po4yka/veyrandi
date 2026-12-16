import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeAgentExample {
    static let lists = [
        "account": "accounts", "unit": "units", "opening": "openings", "category": "categories", "tag": "tags",
        "place": "places", "rule": "rules", "template": "templates", "counterparty": "counterparties",
        "debt": "debts", "investmentAsset": "assets", "investmentHolding": "holdings", "noncashPosition": "noncash",
        "repeatingPayment": "repeatingPayments", "budget": "budgets", "fundingTarget": "targets", "goal": "goals",
    ]

    static let choices: [String: NativeAgentJSON] = [
        "accounts": ["type": texts(AccountType.allCases)],
        "categories": [
            "applicability": texts([CategoryApplicability.expense, .income, .both]),
            "color": texts(CategoryColor.allCases), "icon": texts(CategoryIcon.allCases),
        ],
        "assets": ["kind": texts([AssetKind.share, .fund, .bond, .crypto, .property, .vehicle, .other])],
        "budgets": [
            "mode": texts([BudgetMode.expenseLimit, .cashAssignment]),
            "schedule.rollover": texts([RolloverMode.none, .positiveOnly, .signed]),
        ],
        "counterparties": ["roles": texts(CounterpartyRole.allCases)],
        "debts": ["debt.direction": texts([DebtDirection.owed, .receivable])],
        "holdings": ["policy": texts([CostBasisPolicy.fifo, .average, .selectedLots])],
        "noncash": ["direction": texts(NoncashDirection.allCases)],
        "repeatingPayments": ["direction": texts([ObligationDirection.payable, .receivable])],
    ]

    private let book: LedgerBook
    private let read: FinancialEngineRead
    private let device: UUID
    private let today: FinancialDate
    private let instant: Date
    private let metadata: RecordMetadata
    private let unit: AccountUnit?
    private let currency: Currency
    private let amount: Money

    init(read: FinancialEngineRead, device: UUID, today: FinancialDate, instant: Date) throws {
        self.read = read
        self.device = device
        self.today = today
        self.instant = instant
        book = read.ledger
        metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: instant)
        unit = book.units.first { $0.metadata.state.isActive }
        currency = unit?.currency ?? .eur
        amount = try Money("100", currency: currency)
    }

    func operation(for list: String) throws -> NativeAgentJSON? {
        guard let operation = try catalog(list) ?? capital(list) ?? planning(list) else { return nil }
        let wire = try JSONDecoder().decode(
            NativeAgentJSON.self, from: JSONEncoder().encode(LedgerWireOperation(operation)))
        guard case .object(let fields) = wire, let (kind, value) = fields.first, let value = value["_0"] else {
            return nil
        }
        return ["kind": .string(kind), "value": value]
    }

    private func catalog(_ list: String) throws -> LedgerCommandOperation? {
        switch list {
        case "accounts": return try .account(Account(metadata: metadata, name: "Account", type: .bank))
        case "units":
            return try .unit(
                AccountUnit(metadata: metadata, account: reference(EntityID<Account>()), currency: currency))
        case "openings":
            let owner = try AccountUnit(
                metadata: metadata, account: reference(EntityID<Account>()), currency: currency)
            return try .opening(AccountOpening(metadata: metadata, unit: owner, amount: amount, date: today))
        case "categories": return try .category(Category(metadata: metadata, name: "Category", color: .groceries))
        case "tags": return try .tag(Tag(metadata: metadata, name: "Tag"))
        case "places": return try .place(Place(metadata: metadata, name: "Place"))
        case "counterparties":
            return try .counterparty(Counterparty(metadata: metadata, name: "Name", roles: [.person]))
        case "rules":
            return try .rule(
                ClassificationRule(
                    metadata: metadata, rank: 0, conditions: [.textContains("text")],
                    action: .init(excludedFromReports: true)))
        case "templates":
            return try .template(
                EntryTemplate(
                    metadata: metadata, name: "Template", currency: currency, candidate: .init(purpose: .expense)))
        default: return nil
        }
    }

    private func capital(_ list: String) throws -> LedgerCommandOperation? {
        switch list {
        case "debts":
            let debt = try Debt(
                metadata: metadata, definition: .init(name: "Debt", direction: .owed, principal: amount))
            return try .debt(DebtPlan(debt: debt, opened: today, policy: .init(accrual: .interestFree)))
        case "assets":
            let asset = try Asset(
                metadata: metadata,
                definition: .init(name: "Asset", kind: .fund, unitName: "units", quantityPrecision: 2))
            return try .investmentAsset(InvestmentAsset(asset: asset))
        case "holdings":
            let position = try AssetPosition(
                metadata: metadata, asset: reference(EntityID<Asset>()),
                basis: .init(quantity: .init("1"), ownership: .one, cost: amount, asOf: today, costPolicy: .fifo))
            let lot = try CostLot(
                metadata: metadata, position: reference(position.id),
                basis: .init(acquired: today, quantity: .init("1"), cost: amount))
            return try .investmentHolding(
                InvestmentHoldingPlan(position: position, costCurrency: currency, records: .init(lots: [lot])))
        case "noncash":
            return try .noncashPosition(
                NoncashPosition(
                    metadata: metadata, definition: .init(name: "Position", direction: .asset),
                    valuations: [.init(date: today, value: amount, source: "Estimate", recordedAt: instant)]))
        default: return nil
        }
    }

    private func planning(_ list: String) throws -> LedgerCommandOperation? {
        switch list {
        case "repeatingPayments":
            guard let unit else { return nil }
            let input = try NativeRepeatingPaymentInput(
                spaceID: book.spaceID, name: "Payment", amount: amount, isEstimate: false,
                account: reference(unit.id), category: nil, note: nil,
                schedule: .monthly(every: 1, day: today.day), missingDay: .lastValidDay, start: today,
                timeZoneIdentifier: TimeZone.current.identifier)
            return try NativeOccurrenceCommands.save(
                input, read: read, stamp: .init(operationID: UUID(), deviceID: device, instant: instant)
            ).command.operations.first
        case "budgets":
            let budget = try Budget(
                metadata: metadata, definition: .init(name: "Budget", mode: .expenseLimit, currency: currency))
            return try .budget(
                BudgetPlan.make(
                    budget: budget,
                    schedule: .init(
                        anchor: today, cycle: .weeks(1), horizon: .init(start: today, end: today.adding(days: 13)),
                        limit: amount, rollover: .init())))
        case "targets":
            return try .fundingTarget(
                FundingTarget(metadata: metadata, name: "Goal", definition: .init(purpose: .goal, target: amount)))
        case "goals":
            return try .goal(SavingsGoal(metadata: metadata, target: reference(EntityID<FundingTarget>())))
        default: return nil
        }
    }

    private func reference<T>(_ id: EntityID<T>) -> ScopedReference<T> { .init(spaceID: book.spaceID, id: id) }

    private static func texts<T: RawRepresentable<String>>(_ values: [T]) -> NativeAgentJSON {
        .array(values.map { .string($0.rawValue) })
    }
}
