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
    init(_ value: NativeOverviewTrip) {
        id = value.id; name = value.definition.name; kind = value.definition.kind.rawValue
        dates = .init(value.definition.dates); budget = .init(value.definition.budget)
        events = value.linkedEventIDs.sorted { $0.uuidString < $1.uuidString }; closed = value.isClosed
    }
    func value() throws -> NativeOverviewTrip {
        guard let kind = ContextKind(rawValue: kind), Set(events).count == events.count else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: id, definition: .init(name: name, kind: kind, dates: dates.value(), budget: budget.value()),
            linkedEventIDs: Set(events), isClosed: closed)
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
