import Foundation

enum PlanningEngineArithmetic {
    static func zero(_ currency: Currency) -> ExactQuantity {
        ExactQuantity(value: .zero, unit: .money(currency))
    }
    static func positive(_ value: ExactQuantity) -> ExactQuantity {
        value.value.isNegative ? ExactQuantity(value: .zero, unit: value.unit) : value
    }
    static func minimum(_ left: ExactQuantity, _ right: ExactQuantity) throws -> ExactQuantity {
        try left.unit.requireMatching(right.unit)
        return try left.value.compared(to: right.value) == .orderedDescending ? right : left
    }
}
