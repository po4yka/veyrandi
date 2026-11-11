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
    let kind: String
    let dates: LedgerWireDateRange
    let budget: LedgerWireMoney
    let events: [UUID]
    let closed: Bool
    let travel: String?
    let members: [String]
    let payers: [NativeOverviewWirePayer]
    let settlements: [NativeOverviewWireSettlement]
    let categoryPlan: [NativeOverviewWireCategoryBudget]
    init(_ value: NativeOverviewTrip) {
        id = value.id; name = value.definition.name; kind = value.definition.kind.rawValue
        dates = .init(value.definition.dates); budget = .init(value.definition.budget)
        events = value.linkedEventIDs.sorted { $0.uuidString < $1.uuidString }; closed = value.isClosed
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
        guard let kind = ContextKind(rawValue: kind), Set(events).count == events.count else {
            throw LedgerPersistenceError.invalidArchive
        }
        guard Set(payers.map(\.event)).count == payers.count else { throw LedgerPersistenceError.invalidArchive }
        let sharing = try NativeTripSharing(
            members: members, payers: Dictionary(uniqueKeysWithValues: payers.map { ($0.event, $0.member) }),
            settlements: settlements.map { try $0.value() })
        return try .init(
            id: id, definition: .init(name: name, kind: kind, dates: dates.value(), budget: budget.value()),
            linkedEventIDs: Set(events), isClosed: closed,
            extras: .init(
                travelCurrency: travel.map { try Currency(code: $0) }, sharing: sharing,
                categoryPlan: categoryPlan.map {
                    try .init(category: .init($0.category), planned: $0.planned.value())
                }))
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
    let name: String
    let cost: LedgerWireMoney
    let pay: LedgerWireMoney
    let hours: String
    let period: LedgerWireDateRange
    init(_ value: NativeOverviewWorkInsight) {
        name = value.name; cost = .init(value.cost); pay = .init(value.netPay)
        hours = value.paidHours.canonicalString; period = .init(value.period)
    }
    func value() throws -> NativeOverviewWorkInsight {
        let hours = try ExactDecimal(hours)
        guard hours.canonicalString == self.hours else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            name: name, cost: cost.value(), netPay: pay.value(), paidHours: hours, period: period.value())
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
