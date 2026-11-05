import Foundation
import VeyrandiCore

struct LedgerWireDebtSettlement: Codable {
    enum Kind: Codable { case payment(LedgerWireReference), waiver, writeOff }
    struct Part: Codable {
        let component: LedgerWireReference
        let actual: LedgerWireMoney
        let portion: String?
        init(_ value: DebtActualPart) {
            component = .init(value.component); actual = .init(value.actualMoney)
            switch value.portion {
            case .principal: portion = "principal"
            case .interest: portion = "interest"
            case .fees: portion = "fees"
            case nil: portion = nil
            }
        }
        func value() throws -> DebtActualPart {
            let selected: DebtSettlementPortion?
            switch portion {
            case "principal": selected = .principal
            case "interest": selected = .interest
            case "fees": selected = .fees
            case nil: selected = nil
            default: throw LedgerPersistenceError.invalidArchive
            }
            return try .init(component: component.value(), actualMoney: actual.value(), portion: selected)
        }
    }
    let id: UUID
    let metadata: LedgerWireMetadata
    let debt: LedgerWireReference
    let kind: Kind
    let principal: LedgerWireMoney
    let interest: LedgerWireMoney
    let fees: LedgerWireMoney
    let actual: LedgerWireMoney?
    let rate: LedgerWireRate?
    let date: LedgerWireDay
    let parts: [Part]
    let reason: String?
    let reversalReason: String?
    init(_ value: DatedDebtSettlement) {
        let record = value.settlement
        id = record.id.rawValue; metadata = .init(record.metadata); debt = .init(record.debt)
        switch record.kind {
        case .payment(let ref): kind = .payment(.init(ref))
        case .waiver: kind = .waiver
        case .writeOff: kind = .writeOff
        }
        principal = .init(record.amounts.principal); interest = .init(record.amounts.interest)
        fees = .init(record.amounts.fees); actual = record.amounts.actualMoney.map(LedgerWireMoney.init)
        rate = record.amounts.exchangeRate.map(LedgerWireRate.init)
        date = .init(value.date); parts = value.actualParts.map(Part.init)
        reason = value.reason; reversalReason = value.reversalReason
    }
    func value() throws -> DatedDebtSettlement {
        let decoded: DebtSettlementKind
        switch kind {
        case .payment(let ref): decoded = .payment(ref.value())
        case .waiver: decoded = .waiver
        case .writeOff: decoded = .writeOff
        }
        let settlement = try DebtSettlement(
            id: .init(id), metadata: metadata.value(), debt: debt.value(), kind: decoded,
            amounts: .init(
                principal: principal.value(), interest: interest.value(), fees: fees.value(),
                actualMoney: actual?.value(), exchangeRate: rate?.value()))
        return try .init(
            settlement, date: date.value(), actualParts: parts.map { try $0.value() }, reason: reason,
            reversalReason: reversalReason)
    }
}
