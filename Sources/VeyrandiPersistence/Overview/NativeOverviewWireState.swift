import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewWireBlock: Codable {
    let kind: String
    let hidden: Bool
    init(_ value: DashboardBlock) { kind = String(describing: value.kind); hidden = value.hidden }
    func value() throws -> DashboardBlock {
        guard let kind = DashboardBlockKind.allCases.first(where: { String(describing: $0) == kind }) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return .init(kind: kind, hidden: hidden)
    }
}

struct NativeOverviewWireTrip: Codable {
    let id: UUID
    let name: String
    let dates: LedgerWireDateRange
    let budget: LedgerWireMoney
    let events: [UUID]
    let evenExpenses: [UUID]
    let closed: Bool
    let travel: String?
    let members: [String]
    let payers: [NativeOverviewWirePayer]
    let settlements: [NativeOverviewWireSettlement]
    let categoryPlan: [NativeOverviewWireCategoryBudget]
    init(_ value: NativeOverviewTrip) {
        id = value.id; name = value.definition.name
        dates = .init(value.definition.dates); budget = .init(value.definition.budget)
        events = value.linkedEventIDs.sorted { $0.uuidString < $1.uuidString }; closed = value.isClosed
        evenExpenses = value.evenExpenseIDs.sorted { $0.uuidString < $1.uuidString }
        let sharing = value.extras.sharing
        travel = value.extras.travelCurrency?.code; members = sharing.members
        payers = sharing.payers.sorted { $0.key.uuidString < $1.key.uuidString }
            .map { .init(event: $0.key, member: $0.value) }
        settlements = sharing.settlements.map(NativeOverviewWireSettlement.init)
        categoryPlan = value.extras.categoryPlan.map {
            .init(category: $0.category.rawValue, planned: .init($0.planned))
        }
    }
    func value() throws -> NativeOverviewTrip {
        guard Set(events).count == events.count, Set(evenExpenses).count == evenExpenses.count else {
            throw LedgerPersistenceError.invalidArchive
        }
        guard Set(payers.map(\.event)).count == payers.count else { throw LedgerPersistenceError.invalidArchive }
        let sharing = try NativeTripSharing(
            members: members, payers: Dictionary(uniqueKeysWithValues: payers.map { ($0.event, $0.member) }),
            settlements: settlements.map { try $0.value() })
        return try .init(
            id: id, definition: .init(name: name, dates: dates.value(), budget: budget.value()),
            linkedEventIDs: Set(events), isClosed: closed,
            extras: .init(
                travelCurrency: travel.map { try Currency(code: $0) }, sharing: sharing,
                categoryPlan: categoryPlan.map {
                    try .init(category: .init($0.category), planned: $0.planned.value())
                }), evenExpenseIDs: Set(evenExpenses))
    }
}

struct NativeOverviewWireCategoryBudget: Codable {
    let category: UUID
    let planned: LedgerWireMoney
}

struct NativeOverviewWirePayer: Codable {
    let event: UUID
    let member: Int
}

struct NativeOverviewWireSettlement: Codable {
    struct Transfer: Codable {
        let from: Int
        let recipient: Int
        let amount: LedgerWireMoney
    }
    let day: LedgerWireDay
    let transfers: [Transfer]
    init(_ value: NativeTripSettlement) {
        day = .init(value.day)
        transfers = value.transfers.map { .init(from: $0.from, recipient: $0.recipient, amount: .init($0.amount)) }
    }
    func value() throws -> NativeTripSettlement {
        try .init(
            day: day.value(),
            transfers: transfers.map { try .init(from: $0.from, recipient: $0.recipient, amount: $0.amount.value()) })
    }
}

struct NativeOverviewWireWork: Codable {
    struct Cost: Codable {
        let kind: String
        let id: UUID?
        let name: String?
        let amount: LedgerWireMoney?
    }
    let cost: Cost?
    let jobs: [UUID]?
    let basis: String?
    let source: String?
    let pay: LedgerWireMoney?
    let hours: String?
    let period: LedgerWireDateRange
    init(_ value: NativeOverviewWorkInsight) {
        switch value.cost {
        case nil: cost = nil
        case .plan(let id): cost = .init(kind: "plan", id: id, name: nil, amount: nil)
        case .record(let id): cost = .init(kind: "record", id: id.rawValue, name: nil, amount: nil)
        case .price(let name, let amount): cost = .init(kind: "price", id: nil, name: name, amount: .init(amount))
        }
        switch value.earnings {
        case .jobs(let ids, let pay, let hours):
            jobs = ids.map(\.rawValue); basis = pay.rawValue; source = hours.rawValue; self.pay = nil; self.hours = nil
        case .entered(let pay, let hours):
            jobs = nil; basis = nil; source = nil; self.pay = .init(pay); self.hours = hours.canonicalString
        }
        period = .init(value.period)
    }
    func value() throws -> NativeOverviewWorkInsight {
        try .init(cost: cost.map(Self.cost), earnings: earnings(), period: period.value())
    }
    private static func cost(_ cost: Cost) throws -> NativeWorkCost {
        switch (cost.kind, cost.id, cost.name, cost.amount) {
        case ("plan", let id?, nil, nil): .plan(id)
        case ("record", let id?, nil, nil): .record(.init(id))
        case ("price", nil, let name?, let amount?): .price(name: name, amount: try amount.value())
        default: throw LedgerPersistenceError.invalidArchive
        }
    }
    private func earnings() throws -> NativeWorkEarnings {
        let payBasis = basis.flatMap { NativeWorkPayBasis(rawValue: $0) }
        let hoursSource = source.flatMap { NativeWorkHoursSource(rawValue: $0) }
        switch (jobs, payBasis, hoursSource, pay, hours) {
        case (let jobs?, let basis?, let source?, nil, nil):
            return .jobs(jobs.map { .init($0) }, pay: basis, hours: source)
        case (nil, nil, nil, let pay?, let text?):
            let hours = try ExactDecimal(text)
            guard hours.canonicalString == text, basis == nil, source == nil else {
                throw LedgerPersistenceError.invalidArchive
            }
            return .entered(netPay: try pay.value(), paidHours: hours)
        default: throw LedgerPersistenceError.invalidArchive
        }
    }
}

struct NativeOverviewWireState: Codable {
    let format: String
    let owner: UUID
    let space: UUID
    let revision: UInt64
    let blocks: [NativeOverviewWireBlock]
    let mode: String
    let trips: [NativeOverviewWireTrip]
    let work: NativeOverviewWireWork?
    init(_ value: NativeOverviewState) {
        format = "veyrandi-overview"; owner = value.scope.ownerID.rawValue; space = value.scope.spaceID.rawValue
        revision = value.revision.rawValue; blocks = value.blocks.map(NativeOverviewWireBlock.init)
        mode = value.cashFlowMode.rawValue; trips = value.trips.map(NativeOverviewWireTrip.init)
        work = value.workInsight.map(NativeOverviewWireWork.init)
    }
    func value() throws -> NativeOverviewState {
        guard format == "veyrandi-overview", let mode = NativeOverviewCashFlowMode(rawValue: mode) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            scope: .init(ownerID: .init(owner), spaceID: .init(space)), revision: .init(revision),
            blocks: blocks.map { try $0.value() }, cashFlowMode: mode, trips: trips.map { try $0.value() },
            workInsight: work?.value())
    }
}
