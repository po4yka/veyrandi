public import Foundation
public import VeyrandiCore

extension NativeCommitments {
    public static func waiting(
        _ waits: [NativePurchaseWait], from threshold: Money, rates: NativeRatesToday?, at now: Date
    ) -> [NativePurchaseWait] {
        waits.filter { $0.status(at: now) == .waiting && reaches(threshold, price: $0.price, rates: rates) }
            .sorted { $0.endsAt < $1.endsAt }
    }

    private static func reaches(_ threshold: Money, price: Money, rates: NativeRatesToday?) -> Bool {
        if price.currency == threshold.currency { return price.amount >= threshold.amount }
        do {
            guard let value = try rates?.exact(price, in: threshold.currency) else { return false }
            return try value.value.compared(to: ExactRational(threshold.amount)) != .orderedAscending
        } catch {
            NativeFailureLog.record("spending rule wait", error)
            return false
        }
    }
}

extension NativePurchaseWait {
    public func progress(at now: Date) -> Double {
        let whole = endsAt.timeIntervalSince(startedAt)
        guard whole > 0 else { return 1 }
        return min(max(now.timeIntervalSince(startedAt) / whole, 0), 1)
    }
}

extension NativeCommitmentChange {
    public var scheduledAt: Date { effectiveAt.addingTimeInterval(-NativeSpendingCommitment.looseningDelay) }

    public func progress(at now: Date) -> Double {
        min(max(now.timeIntervalSince(scheduledAt) / NativeSpendingCommitment.looseningDelay, 0), 1)
    }
}
