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
#endif
