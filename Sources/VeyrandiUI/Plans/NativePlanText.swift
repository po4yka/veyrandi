#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The words of plan kinds, statuses, and wishlist states, and the plan amounts. Hidden mode shows the currency
    /// with dots and says that amounts are hidden.
    enum NativePlanText {
        static let expenseKinds: [PlanKind] = [.event, .relocation, .repair, .other]
        static let kinds: [PlanKind] = [.purchase] + expenseKinds
        static let statuses: [NativePlanStatus] = [.draft, .active, .onHold, .completed, .cancelled]

        static func kind(_ kind: PlanKind) -> String {
            switch kind {
            case .purchase: "Purchase"
            case .event: "Event"
            case .relocation: "Relocation"
            case .repair: "Repair"
            case .other: "Other"
            }
        }

        static func status(_ status: NativePlanStatus) -> String {
            switch status {
            case .draft: "Draft"
            case .active: "Active"
            case .onHold: "On hold"
            case .completed: "Completed"
            case .cancelled: "Cancelled"
            }
        }

        static let costKinds: [CostKind] = [.item, .fee, .delivery, .tax, .contingency]

        static func costKind(_ kind: CostKind) -> String {
            switch kind {
            case .item: "Item"
            case .tax: "Tax"
            case .fee: "Service fee"
            case .delivery: "Delivery"
            case .contingency: "Contingency"
            case .deposit: "Deposit"
            case .runningCost: "Running cost"
            }
        }

        static func frequency(_ value: NativePlanCostFrequency) -> String {
            switch value {
            case .once: "Once"
            case .monthly: "Monthly"
            case .yearly: "Yearly"
            }
        }

        static func stageKind(_ value: NativePlanStageKind) -> String {
            switch value {
            case .deposit: "Deposit"
            case .payment: "Payment"
            case .balance: "Balance"
            }
        }

        static func confidence(_ value: NativePlanConfidence) -> String {
            switch value {
            case .low: "Low"
            case .medium: "Medium"
            case .high: "High"
            }
        }

        static func priority(_ value: NativePlanPriority) -> String {
            switch value {
            case .low: "Low"
            case .normal: "Normal"
            case .high: "High"
            }
        }

        /// A change with its sign: a rise starts with a plus.
        static func signed(_ value: Money, locale: Locale) -> String {
            let text = Localizer(locale: locale).money(value)
            return value.amount.isPositive ? "+" + text : text
        }

        static func wishlist(_ state: NativeWishlistState) -> String {
            switch state {
            case .wanted: "Wanted"
            case .postponed: "Postponed"
            case .removed: "Removed"
            case .bought: "Bought"
            }
        }

        /// The kind, status, wishlist state, target date, and archive state of a row, in the locale.
        static func details(_ plan: NativePlan, locale: Locale) -> [String] {
            let localizer = Localizer(locale: locale)
            var parts = [kind(plan.kind), status(plan.status)].map { localizer(String.LocalizationValue($0)) }
            if let state = plan.wishlist { parts.append(localizer(String.LocalizationValue(wishlist(state)))) }
            if let target = plan.targetDate { parts.append(day(target, locale: locale)) }
            if plan.archived { parts.append(localizer("Archived")) }
            return parts
        }

        static func day(_ value: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year().locale(locale)) ?? ""
        }

        /// The text of an editable amount, with no group separator so the strict parser reads it back.
        static func input(_ value: Money, locale: Locale) -> String {
            value.amount.decimalValue.formatted(
                .number.locale(locale).grouping(.never).precision(.fractionLength(0...value.currency.minorUnits)))
        }
    }

    /// One amount of a plan. Hidden mode shows the currency with dots and speaks no value.
    /// A payment or a funding use that counts for nothing, named by the date of its record and its amount.
    struct NativeInactiveLinkRow: View {
        let title: LocalizedStringKey
        let link: NativeInactiveLink
        @Environment(\.locale) private var locale

        var body: some View {
            LabeledContent {
                NativePlanAmount(value: link.amount)
            } label: {
                Text.shell(title)
                if let day = link.recordDate.map({ NativePlanText.day($0, locale: locale) }) {
                    switch link.reason {
                    case .removedRecord: Text.shell("The linked record of \(day) was removed.")
                    case .aboveRecord: Text.shell("The linked record of \(day) is now smaller than the linked amount.")
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.link.inactive")
        }
    }

    struct NativePlanAmount: View {
        let value: Money
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if hidden {
                Text(HeroFigure.parts(for: .hidden(value.currency), locale: locale))
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
            } else {
                Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
            }
        }
    }
#endif
