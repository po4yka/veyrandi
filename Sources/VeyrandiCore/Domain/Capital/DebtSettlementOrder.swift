import Foundation

enum DebtSettlementOrder {
    static func before(_ first: DatedDebtSettlement, _ second: DatedDebtSettlement) -> Bool {
        if first.date != second.date { return first.date < second.date }
        let left = isPayment(first.settlement)
        let right = isPayment(second.settlement)
        if left != right { return !left }
        return first.settlement.id.rawValue.uuidString < second.settlement.id.rawValue.uuidString
    }
    private static func isPayment(_ settlement: DebtSettlement) -> Bool {
        if case .payment = settlement.kind { return true }
        return false
    }
}
