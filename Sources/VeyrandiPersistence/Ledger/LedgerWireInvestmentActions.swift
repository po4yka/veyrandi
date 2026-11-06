import Foundation
import VeyrandiCore

struct LedgerWireCorporateAction: Codable {
    enum Kind: Codable {
        case split(String), distribution(LedgerWireMoney), conversion(LedgerWireReference, String)
        case adjustment(LedgerWireReference, Bool, String)
        case received(LedgerWireReference, LedgerWireMoney, LedgerWireReference)
        init(_ value: CorporateActionKind) {
            switch value {
            case .split(let ratio): self = .split(ratio.canonicalString)
            case .distribution(let money): self = .distribution(.init(money))
            case .conversion(let target, let ratio): self = .conversion(.init(target), ratio.canonicalString)
            case .quantityAdjustment(let position, let increase, let quantity):
                self = .adjustment(.init(position), increase, quantity.canonicalString)
            case .positionDistribution(let position, let amount, let event):
                self = .received(.init(position), .init(amount), .init(event))
            }
        }
        func value() throws -> CorporateActionKind {
            switch self {
            case .split(let ratio): return try .split(ratio: .init(ratio))
            case .distribution(let money): return try .distribution(perUnit: money.value())
            case .conversion(let target, let ratio): return try .conversion(target: target.value(), ratio: .init(ratio))
            case .adjustment(let position, let increase, let quantity):
                return try .quantityAdjustment(
                    position: position.value(), increase: increase, quantity: .init(quantity))
            case .received(let position, let amount, let event):
                return try .positionDistribution(
                    position: position.value(), amount: amount.value(), cashEvent: event.value())
            }
        }
    }
    let id: UUID
    let metadata: LedgerWireMetadata
    let asset: LedgerWireReference
    let date: LedgerWireDay
    let kind: Kind
    init(_ value: CorporateAction) {
        id = value.id.rawValue; metadata = .init(value.metadata); asset = .init(value.asset)
        date = .init(value.date); kind = .init(value.kind)
    }
    func value() throws -> CorporateAction {
        try .init(
            id: .init(id), metadata: metadata.value(), asset: asset.value(), date: date.value(), kind: kind.value())
    }
}

enum LedgerWireCorporateBasis: Codable {
    case preserve, fraction(String), replacement(LedgerWireInvestmentQuantity?), unknown
    init(_ value: CorporateBasisTreatment) {
        switch value {
        case .preserve: self = .preserve
        case .fraction(let fraction): self = .fraction(fraction.canonicalString)
        case .replacement(let quantity): self = .replacement(quantity.map(LedgerWireInvestmentQuantity.init))
        case .unknown: self = .unknown
        }
    }
    func value() throws -> CorporateBasisTreatment {
        switch self {
        case .preserve: return .preserve
        case .fraction(let fraction): return try .fraction(.init(fraction))
        case .replacement(let quantity): return try .replacement(quantity?.value())
        case .unknown: return .unknown
        }
    }
}
struct LedgerWireCorporateLots: Codable {
    struct Lot: Codable {
        let reference: LedgerWireReference
        let acquired: LedgerWireDay
        let quantity: String
        let cost: LedgerWireInvestmentQuantity?
        init(_ value: CostInventoryLot) {
            reference = .init(value.lot); acquired = .init(value.acquired)
            quantity = value.quantity.canonicalString; cost = value.cost.map(LedgerWireInvestmentQuantity.init)
        }
        func value() throws -> CostInventoryLot {
            try .init(
                lot: reference.value(), acquired: acquired.value(), quantity: .init(quantity), cost: cost?.value())
        }
    }
    let action: LedgerWireReference
    let lots: [Lot]
    let basis: LedgerWireCorporateBasis
    let added: UUID?
    init(_ value: CorporateLotAdjustment) {
        action = .init(value.action); lots = value.lots.map(Lot.init); basis = .init(value.basis)
        added = value.addedLot?.rawValue
    }
    func value() throws -> CorporateLotAdjustment {
        try .init(
            action: action.value(), lots: lots.map { try $0.value() }, basis: basis.value(),
            addedLot: added.map { .init($0) })
    }
}
