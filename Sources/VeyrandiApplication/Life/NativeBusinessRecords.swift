public import Foundation
public import VeyrandiCore

/// Source records that a business can allocate, the allocation rules, and the summary of the allocations.
public enum NativeBusinessRecords {
    /// One component of an active actual record in the business currency.
    public struct Source: Hashable, Sendable, Identifiable {
        public let event: LedgerEvent
        public let component: EventComponent
        public var id: EntityID<EventComponent> { component.id }
    }

    public enum AllocationError: Error, Hashable, Sendable {
        /// The record is missing, not active, not in the business currency, or not for this purpose.
        case chooseRecord
        /// The amount is not more than zero at entry precision.
        case amount
        /// The amount is more than the part of the component that no other allocation uses.
        case exceedsRecord
        /// The client is not a client of this business.
        case chooseClient
    }

    public struct Summary: Hashable, Sendable {
        public let income: Money
        public let expenses: Money
        /// Income less expenses, exact.
        public let profit: Money
    }

    /// The component purposes a business purpose can allocate.
    public static func purposes(for purpose: BusinessPurpose) -> Set<ComponentPurpose> {
        switch purpose {
        case .income: [.income]
        case .reimbursement: [.income, .refund]
        case .expense: [.expense, .fee]
        case .assetPurchase: [.expense, .assetPrincipal]
        }
    }

    /// The most recent eligible components first, at most `limit`.
    public static func sources(
        in book: LedgerBook, currency: Currency, purpose: BusinessPurpose, today: FinancialDate, limit: Int = 50
    ) -> [Source] {
        let allowed = purposes(for: purpose)
        let events = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= today }
            .sorted {
                ($0.dates.financialDate, $0.dates.recordedAt) > ($1.dates.financialDate, $1.dates.recordedAt)
            }
        var result: [Source] = []
        for event in events {
            for component in event.components
            where allowed.contains(component.purpose) && component.amount.currency == currency {
                result.append(.init(event: event, component: component))
                if result.count == limit { return result }
            }
        }
        return result
    }

    /// Why an allocation is left out of the rows, the summary, and the CSV.
    public enum Gap: Hashable, Sendable, Comparable {
        /// The record is missing or not active, or its component is gone or no longer fits the allocation.
        case sourceUnavailable
        /// The allocations of all businesses on the component are more than its amount.
        case exceedsCoverage
    }

    /// One included allocation and its source record.
    public struct Row: Hashable, Sendable {
        public let allocation: NativeBusinessAllocation
        public let event: LedgerEvent
    }

    /// The included rows by date and then by identity, and the gap of each left-out allocation. An allocation dated
    /// after today is left out without a gap.
    public struct Read: Hashable, Sendable {
        public let rows: [Row]
        public let gaps: [UUID: Gap]
        /// The distinct gaps, in a fixed order.
        public var kinds: [Gap] { Set(gaps.values).sorted() }
    }

    /// Checks one new or edited allocation against the book and the allocations of every business in `life` on the
    /// same component. `business` replaces its stored copy in `life`.
    public static func check(
        _ allocation: NativeBusinessAllocation, business: NativeBusiness, in life: NativeLifeBook, book: LedgerBook
    ) throws(AllocationError) {
        guard let event = book.events.first(where: { $0.id == allocation.event }), event.metadata.state.isActive,
            let component = event.components.first(where: { $0.id == allocation.component }),
            fits(component, purpose: allocation.purpose, currency: business.currency),
            allocation.amount.currency == business.currency
        else { throw .chooseRecord }
        guard allocation.amount.isPositive, (try? allocation.amount.requireEntryPrecision()) != nil else {
            throw .amount
        }
        guard allocation.client.map({ id in business.clients.contains { $0.id == id } }) ?? true else {
            throw .chooseClient
        }
        let others = claims(on: component.id, business: business, in: life).filter { $0.id != allocation.id }
        guard let used = total(others + [allocation]), used <= component.amount.amount else { throw .exceedsRecord }
    }

    /// The allocations of `business` whose source is active, still fits, and is inside the claim cap of all
    /// businesses in `life`, dated today or earlier.
    public static func read(
        _ business: NativeBusiness, in life: NativeLifeBook, book: LedgerBook, today: FinancialDate
    ) -> Read {
        let events = Dictionary(book.events.map { ($0.id, $0) }) { first, _ in first }
        var rows: [Row] = []
        var gaps: [UUID: Gap] = [:]
        for allocation in business.allocations {
            guard let event = events[allocation.event], event.metadata.state.isActive,
                let component = event.components.first(where: { $0.id == allocation.component }),
                fits(component, purpose: allocation.purpose, currency: business.currency),
                allocation.amount.currency == business.currency
            else {
                gaps[allocation.id] = .sourceUnavailable
                continue
            }
            guard let used = total(claims(on: component.id, business: business, in: life)),
                used <= component.amount.amount
            else {
                gaps[allocation.id] = .exceedsCoverage
                continue
            }
            if event.dates.financialDate <= today { rows.append(.init(allocation: allocation, event: event)) }
        }
        rows.sort {
            ($0.event.dates.financialDate, $0.allocation.id.uuidString)
                < ($1.event.dates.financialDate, $1.allocation.id.uuidString)
        }
        return Read(rows: rows, gaps: gaps)
    }

    /// Income, expenses, and profit of the included allocations, or nil when an allocation has a gap. Asset
    /// purchases and reimbursements are not in the profit.
    public static func summary(
        _ business: NativeBusiness, in life: NativeLifeBook, book: LedgerBook, today: FinancialDate
    ) throws -> Summary? {
        let read = read(business, in: life, book: book, today: today)
        guard read.gaps.isEmpty else { return nil }
        var income = Money(.zero, currency: business.currency)
        var expenses = income
        for row in read.rows {
            switch row.allocation.purpose {
            case .income: income = try income.adding(row.allocation.amount)
            case .expense: expenses = try expenses.adding(row.allocation.amount)
            case .assetPurchase, .reimbursement: break
            }
        }
        return Summary(income: income, expenses: expenses, profit: try income.subtracting(expenses))
    }

    private static func fits(_ component: EventComponent, purpose: BusinessPurpose, currency: Currency) -> Bool {
        purposes(for: purpose).contains(component.purpose) && component.amount.currency == currency
    }

    /// The allocations of every business on `component`, with `business` in place of its stored copy.
    private static func claims(
        on component: EntityID<EventComponent>, business: NativeBusiness, in life: NativeLifeBook
    ) -> [NativeBusinessAllocation] {
        (life.businesses.filter { $0.id != business.id } + [business])
            .flatMap(\.allocations).filter { $0.component == component }
    }

    /// The exact sum of the amounts, or nil when it overflows.
    private static func total(_ allocations: [NativeBusinessAllocation]) -> ExactDecimal? {
        var used = ExactDecimal.zero
        for allocation in allocations {
            guard let sum = try? used.adding(allocation.amount.amount) else { return nil }
            used = sum
        }
        return used
    }

    /// The payee name of the record, else its note, else an empty text.
    public static func title(of event: LedgerEvent, in book: LedgerBook) -> String {
        let payee = event.components.lazy.compactMap(\.counterparty).first.flatMap { reference in
            book.catalog.counterparties.first { $0.id == reference.id }?.name
        }
        return payee ?? event.content.annotations.note ?? ""
    }
}

/// The business records CSV: one row per included allocation (`NativeBusinessRecords.read`). Text cells use the
/// record CSV rule, so a formula character cannot start a cell; amounts are exact canonical decimals. Rows end with
/// CRLF.
public enum NativeBusinessCSVEncoder {
    public static let filename = "business-records.csv"

    public static func header(_ currency: Currency) -> [String] {
        ["Date", "Record", "Client", "Type", "Allocated " + currency.code, "Classification", "Label"]
    }

    public static func encode(
        _ business: NativeBusiness, in life: NativeLifeBook, book: LedgerBook, today: FinancialDate
    ) -> Data {
        var lines = [NativeCSVCell.row(header(business.currency).map { .scalar($0) })]
        let clients = Dictionary(business.clients.map { ($0.id, $0.name) }) { first, _ in first }
        for row in NativeBusinessRecords.read(business, in: life, book: book, today: today).rows {
            let day = row.event.dates.financialDate
            lines.append(
                NativeCSVCell.row([
                    .scalar(String(format: "%04d-%02d-%02d", day.year, day.month, day.day)),
                    .text(NativeBusinessRecords.title(of: row.event, in: book)),
                    .text(row.allocation.client.flatMap { clients[$0] } ?? ""),
                    .scalar(type(row.allocation.purpose)),
                    .scalar(row.allocation.amount.amount.canonicalString),
                    .scalar(row.allocation.classification.rawValue),
                    .text(row.allocation.label ?? ""),
                ]))
        }
        return Data(lines.map { $0 + "\r\n" }.joined().utf8)
    }

    /// The number of data rows, without the header.
    public static func rowCount(
        _ business: NativeBusiness, in life: NativeLifeBook, book: LedgerBook, today: FinancialDate
    ) -> Int {
        NativeBusinessRecords.read(business, in: life, book: book, today: today).rows.count
    }

    private static func type(_ purpose: BusinessPurpose) -> String {
        switch purpose {
        case .income: "income"
        case .expense: "expense"
        case .assetPurchase: "asset"
        case .reimbursement: "reimbursement"
        }
    }
}
