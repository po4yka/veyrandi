import Foundation

struct CashRetentionFragment: Hashable {
    let origin: CashReceiptOrigin
    var amount: ExactRational
}

struct CashRetentionQueue {
    var fragments: [CashRetentionFragment] = []
    var cursor = 0
    var deficit = ExactRational.zero

    mutating func receive(_ fragment: CashRetentionFragment) throws {
        var amount = fragment.amount
        if deficit.isPositive {
            let payment = try Self.minimum(deficit, amount)
            deficit = try deficit.subtracting(payment)
            amount = try amount.subtracting(payment)
        }
        if amount.isPositive { fragments.append(CashRetentionFragment(origin: fragment.origin, amount: amount)) }
    }

    mutating func take(_ amount: ExactRational, fallback: CashReceiptOrigin) throws -> [CashRetentionFragment] {
        var need = amount
        var taken: [CashRetentionFragment] = []
        while need.isPositive && cursor < fragments.count {
            let piece = try Self.minimum(need, fragments[cursor].amount)
            taken.append(CashRetentionFragment(origin: fragments[cursor].origin, amount: piece))
            fragments[cursor].amount = try fragments[cursor].amount.subtracting(piece)
            need = try need.subtracting(piece)
            if fragments[cursor].amount.isZero { cursor += 1 }
        }
        if need.isPositive {
            taken.append(CashRetentionFragment(origin: fallback, amount: need))
            deficit = try deficit.adding(need)
        }
        return taken
    }

    var remaining: [CashRetentionFragment] { Array(fragments.dropFirst(cursor)) }
    static func minimum(_ left: ExactRational, _ right: ExactRational) throws -> ExactRational {
        try left.compared(to: right) == .orderedDescending ? right : left
    }
}

extension CashReceiptOrigin {
    /// A total order that does not depend on input order: dated receipts oldest first, then the other
    /// origins by kind, then identifier bytes.
    func precedes(_ other: CashReceiptOrigin) -> Bool {
        if rank != other.rank { return rank < other.rank }
        if case .received(_, let left) = self, case .received(_, let right) = other, left != right {
            return left < right
        }
        return CashRetentionStep.bytes(identifier).lexicographicallyPrecedes(CashRetentionStep.bytes(other.identifier))
    }

    private var rank: Int {
        switch self {
        case .received: 0
        case .unknownOpening: 1
        case .unknownMovement: 2
        case .unmatchedSpending: 3
        }
    }

    private var identifier: UUID {
        switch self {
        case .received(let movement, _), .unknownMovement(let movement), .unmatchedSpending(let movement):
            movement.id.rawValue
        case .unknownOpening(let opening):
            opening.id.rawValue
        }
    }
}
