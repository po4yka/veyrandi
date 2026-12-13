#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeRepeatFrequency: String, CaseIterable, Identifiable {
        case never = "Does not repeat", weekly = "Weekly", monthly = "Monthly", yearly = "Yearly"
        var id: String { rawValue }

        init(_ schedule: RecurrenceSchedule) {
            switch schedule {
            case .weekly: self = .weekly
            case .yearly: self = .yearly
            default: self = .monthly
            }
        }

        func schedule(keeping kept: RecurrenceSchedule?, start: FinancialDate) -> RecurrenceSchedule? {
            if let kept, Self(kept) == self { return kept }
            return schedule(start: start)
        }

        func schedule(start: FinancialDate) -> RecurrenceSchedule? {
            switch self {
            case .weekly:
                guard let date = NativeFinancialDay.display(start) else { return nil }
                var calendar = Calendar(identifier: .iso8601)
                calendar.timeZone = .current
                let ordinal = calendar.ordinality(of: .weekday, in: .weekOfYear, for: date) ?? 1
                return .weekly(every: 1, weekdays: [ordinal])
            case .monthly, .never: return .monthly(every: 1, day: start.day)
            case .yearly: return .yearly(every: 1, month: start.month, day: start.day)
            }
        }
    }

    struct NativePlannedPaymentSeed {
        let amount: Money?
        let unit: EntityID<AccountUnit>?
        let category: EntityID<VeyrandiCore.Category>?
        let note: String
        let date: FinancialDate
    }

#endif
