#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        let direction: ObligationDirection
        let amount: Money?
        let unit: EntityID<AccountUnit>?
        let category: EntityID<VeyrandiCore.Category>?
        let note: String
        let date: FinancialDate
    }

    extension ObligationDirection {
        func formTitle(editing: Bool, seeded: Bool, once: Bool) -> LocalizedStringKey {
            let income = self == .receivable
            if editing {
                if once { return income ? "Edit planned income" : "Edit planned payment" }
                return income ? "Edit repeating income" : "Edit repeating payment"
            }
            if seeded { return income ? "Planned income" : "Planned payment" }
            return income ? "New repeating income" : "New repeating payment"
        }
    }

    struct NativePaymentDirectionPicker: View {
        @Binding var direction: ObligationDirection

        var body: some View {
            Picker(selection: $direction) {
                LumenWords("Expense").tag(ObligationDirection.payable)
                LumenWords("Income").tag(ObligationDirection.receivable)
            } label: {
                Text.shell("Type")
            }
            .lumenSegmentedPicker()
            .accessibilityIdentifier("native.repeating.direction")
        }
    }

    struct NativePaymentAccountPicker: View {
        let units: [AccountUnit]
        @Binding var selection: EntityID<AccountUnit>?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LumenPicker(selection: $selection) {
                ForEach(units, id: \.id) { unit in
                    if unit.metadata.state.isActive {
                        Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                    } else {
                        Text.shell("Archived · \(accountName(unit))").tag(Optional(unit.id))
                    }
                }
            } label: {
                Text.shell("Account")
            }
            .accessibilityIdentifier("native.repeating.account")
        }

        private func accountName(_ unit: AccountUnit) -> String {
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
    }
#endif
