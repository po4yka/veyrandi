#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeCashBudgetUseForm {
        struct Actual {
            let event: LedgerEvent
            let component: EventComponent
        }
        var evaluation: NativeBudgetEvaluation? {
            guard let read = ledger.financialRead else { return nil }
            return NativeBudgetAnalysis.evaluateIfAvailable(
                input.budget.plan, read: read, cutoff: input.cutoff, rates: rateSession?.value?.activeRates ?? [])
        }
        var eligibleActuals: [Actual] {
            guard let book = ledger.book, let currency else { return [] }
            var values: [Actual] = []
            for event in book.events where eligible(event) {
                for component in event.components where eligible(component, event: event, currency: currency) {
                    values.append(Actual(event: event, component: component))
                }
            }
            return values
        }
        func eligible(_ event: LedgerEvent) -> Bool {
            event.metadata.state.isActive && input.period.definition.dates.contains(event.dates.financialDate)
                && event.dates.financialDate <= input.cutoff && !event.content.annotations.excludedFromReports
        }
        func eligible(_ component: EventComponent, event: LedgerEvent, currency: Currency) -> Bool {
            let purposes: [ComponentPurpose] = [.expense, .fee, .interest]
            guard component.metadata.state.isActive, purposes.contains(component.purpose),
                component.amount.currency == currency
            else { return false }
            return event.content.classifications.contains { split in
                split.component.id == component.id && split.category?.id == input.budget.category.id
                    && split.metadata.state.hasFinancialEffect
            }
        }
        func actualLabel(_ actual: Actual) -> String {
            let date =
                NativeFinancialDay.display(actual.event.dates.financialDate)?.formatted(
                    .dateTime.shown(in: inputLocale).year().month().day()) ?? ""
            return hidden ? date : date + " · " + Localizer(locale: inputLocale).money(actual.component.amount)
        }
    }

#endif
