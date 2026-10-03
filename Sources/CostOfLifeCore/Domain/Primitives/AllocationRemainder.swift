import Foundation

struct AllocationRemainder {
    let recipientID: UUID
    let units: ExactDecimal
    let remainder: ExactDecimal

    static func make(share: WeightedShare, units: ExactDecimal, total: ExactDecimal) throws -> Self {
        let numerator = try units.multiplied(by: share.weight)
        var dividend = numerator.value
        var divisor = total.value
        var quotient = Decimal()
        let status = NSDecimalDivide(&quotient, &dividend, &divisor, .down)
        guard status == .noError || status == .lossOfPrecision else {
            throw DomainValidationError.outOfRange("allocation division")
        }
        var whole = Decimal()
        NSDecimalRound(&whole, &quotient, 0, .down)
        let wholeUnits = ExactDecimal(value: whole)
        let consumed = try wholeUnits.multiplied(by: total)
        let remainder = try numerator.subtracting(consumed)
        guard !wholeUnits.isNegative, !remainder.isNegative, remainder < total else {
            throw DomainValidationError.precisionLoss
        }
        return Self(recipientID: share.recipientID, units: wholeUnits, remainder: remainder)
    }
}
