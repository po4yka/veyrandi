#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeWorkComparisonState {
        let inputs: NativeOverviewWorkInsight?
        let outcome: Result<NativeWorkResolved, NativeWorkGap>?
        let result: NativeWorkResult?

        var resolved: NativeWorkResolved? {
            if case .success(let value)? = outcome { value } else { nil }
        }
        var gap: NativeWorkGap? {
            if case .failure(let gap)? = outcome { gap } else { nil }
        }
        var hours: QuantizedDecimal? { result?.workHours.quantizedIfRepresentable(scale: 2) }
        var isApproximate: Bool {
            guard let resolved else { return false }
            return resolved.bases.contains { $0.earnings.currency != resolved.cost.currency }
                || hours?.wasRounded == true
        }

        @MainActor
        init(
            content: NativeOverviewContentSession?, life: NativeLifeSession?,
            own: NativeLifeSession?, ledger: NativeLedgerSession, rates: [ExchangeRateBasis], referenceDate: Date?
        ) {
            let saved = content?.value?.workInsight
            let plans = life?.book?.plans ?? []
            let jobs = own?.book?.jobs ?? []
            guard let read = ledger.financialRead, content?.accepts(read) != false,
                let today = ledger.financialDay(referenceDate),
                let inputs = NativeWorkComparison.inputs(saved: saved, plans: plans, jobs: jobs, today: today)
            else {
                self.inputs = saved; outcome = nil; result = nil
                return
            }
            self.inputs = inputs
            outcome = NativeWorkComparison.resolveIfAvailable(
                inputs, jobs: jobs, plans: plans, book: ledger.book, read: read)
            if case .success(let value)? = outcome {
                result = value.calculateIfAvailable(read: read, cutoff: today, rates: rates)
            } else {
                result = nil
            }
        }

        @MainActor
        func askScope(ledger: NativeLedgerSession, referenceDate: Date?) -> ShellAIScopeRequest? {
            guard let resolved, let result, let work = NativeWorkAnalysis(resolved: resolved, result: result),
                let basis = ledger.financialRead?.basis, let today = ledger.financialDay(referenceDate)
            else { return nil }
            return .init(work: work, period: resolved.inputs.period, basis: basis, cutoff: today)
        }

        static func text(_ gap: NativeWorkGap) -> LocalizedStringKey {
            switch gap {
            case .cost: "Choose a cost"
            case .unavailableCost: "The selected purchase is unavailable."
            case .refunded: "The purchase was fully refunded."
            case .job: "Choose a job with pay"
            case .shifts: "No shifts on these dates"
            case .terms: "No pay terms on these dates"
            case .referenceHours: "No reference hours in the pay terms"
            case .rate: "No pay above zero"
            }
        }
    }
#endif
