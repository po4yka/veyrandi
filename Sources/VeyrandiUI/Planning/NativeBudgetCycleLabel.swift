#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// One localized phrase retains number agreement in both supported languages.
    struct NativeBudgetCycleLabel: View {
        let cycle: BudgetCycle
        var body: some View {
            switch cycle {
            case .days(let count): Text("\(count) days", bundle: .module)
            case .weeks(let count): Text("\(count) weeks", bundle: .module)
            case .months(let count): Text("\(count) months", bundle: .module)
            case .years(let count): Text("\(count) years", bundle: .module)
            }
        }
    }
    enum BudgetCycleUnit: String, CaseIterable {
        case days = "Days", weeks = "Weeks", months = "Months", years = "Years"
        func cycle(_ count: Int) -> BudgetCycle {
            switch self {
            case .days: .days(count)
            case .weeks: .weeks(count)
            case .months: .months(count)
            case .years: .years(count)
            }
        }
        static func split(_ cycle: BudgetCycle) -> (Self, Int) {
            switch cycle {
            case .days(let count): (.days, count)
            case .weeks(let count): (.weeks, count)
            case .months(let count): (.months, count)
            case .years(let count): (.years, count)
            }
        }
    }
#endif
