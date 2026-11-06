#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The period that a conversation reads. A chosen start day runs through the cutoff.
    enum NativeSpendingPeriodChoice: String, CaseIterable, Hashable {
        case month, week, thirtyDays, since

        var title: LocalizedStringKey {
            switch self {
            case .month: "This month"
            case .week: "Last 7 days"
            case .thirtyDays: "Last 30 days"
            case .since: "From a chosen day"
            }
        }

        func period(start: Date) -> NativeSpendingRequest.Period? {
            switch self {
            case .month: .month
            case .week: .days(7)
            case .thirtyDays: .days(30)
            case .since: NativeAnalysisConsent.day(start).map { .since($0) }
            }
        }
    }

    struct NativeSpendingPeriodPicker: View {
        /// The start days that give a period of at most `NativeSpendingRequest.longestPeriod` days.
        static func range(_ cutoff: Date) -> ClosedRange<Date> {
            guard let day = NativeAnalysisConsent.day(cutoff),
                let first = try? NativeSpendingRequest.earliestStart(cutoff: day),
                let start = NativeFinancialDay.display(first), start <= cutoff
            else { return cutoff...cutoff }
            return start...cutoff
        }

        /// A start day inside the allowed range of the cutoff.
        static func clamped(_ start: Date, cutoff: Date) -> Date {
            let range = range(cutoff)
            return min(max(start, range.lowerBound), range.upperBound)
        }

        @Binding var choice: NativeSpendingPeriodChoice
        @Binding var start: Date
        let cutoff: Date

        var body: some View {
            Picker(selection: $choice) {
                ForEach(NativeSpendingPeriodChoice.allCases, id: \.self) { Text.shell($0.title).tag($0) }
            } label: {
                Text.shell("Period")
            }
            .accessibilityIdentifier("native.analysis.spending.period")
            if choice == .since {
                DatePicker(selection: $start, in: Self.range(cutoff), displayedComponents: .date) {
                    Text.shell("Start day")
                }
                .accessibilityIdentifier("native.analysis.spending.start")
            }
        }
    }
#endif
