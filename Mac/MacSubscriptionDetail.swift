import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeSubscriptionState {
    var macLabel: LocalizedStringKey {
        switch self {
        case .active: "Active"
        case .paused: "Paused"
        case .archived: "Archived"
        case .ended: "Ended"
        case .cancelling: "Cancelling"
        case .deleted: "Deleted"
        case .trial: "Trial"
        case .prepaid: "Prepaid"
        case .fixedTerm: "Fixed term"
        }
    }
}

struct MacSubscriptionDetail: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let plan: SubscriptionPlan
    let today: FinancialDate
    let edit: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var action: Action?
    @State private var start = Date()
    @State private var end = Date()
    @State private var review: NativeSubscriptionPrepared?
    @State private var issue: Text?

    private enum Action: String, Identifiable {
        case pause = "Pause local renewals", resume = "Resume local renewals"
        case cancel = "Cancel subscription", keep = "Keep subscription"
        case archive = "Archive local tracking", restore = "Restore local tracking", delete = "Move to Trash"
        var id: String { rawValue }
    }

    private var state: NativeSubscriptionState { NativeSubscriptionStatus.state(plan, on: today) }

    var body: some View {
        LabeledContent("Status") { Text(state.macLabel) }
        switch state {
        case .cancelling(let day), .fixedTerm(let day):
            LabeledContent("End date") { MacFinancialDateText(day: day) }
        default: EmptyView()
        }
        if !hidden {
            if let action {
                changes(action)
            } else {
                controls.disabled(!ledger.canSave)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Price history").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                    ForEach(
                        plan.terms.filter { $0.metadata.state.hasFinancialEffect }.sorted {
                            $0.effective.start > $1.effective.start
                        }, id: \.id
                    ) { term in
                        LabeledContent {
                            LumenMoneyText(
                                money: term.charge.target, currency: term.currency, size: .row,
                                estimated: term.charge.low != term.charge.high)
                        } label: {
                            MacFinancialDateText(day: term.effective.start)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if state == .archived {
            option(.restore)
            option(.delete)
        } else {
            Button(state == .ended ? "Reactivate" : "Edit", action: edit)
            if state != .ended {
                option(state == .paused ? .resume : .pause)
                if plan.subscription.profile.cancellation == nil { option(.cancel) }
            }
            if plan.subscription.profile.cancellation?.reversible == true { option(.keep) }
            option(.archive)
        }
    }

    private func option(_ choice: Action) -> some View {
        Button(LocalizedStringKey(choice.rawValue), role: choice == .delete ? .destructive : nil) {
            issue = nil
            start = max(plan.horizon.start, today).macDate ?? Date()
            let next = NativeSubscriptionStatus.nextChargeIfAvailable(plan, after: today)
            end = next.flatMap { $0.addingDaysIfInRange(-1) }.map { max($0, plan.horizon.start) }?.macDate ?? start
            action = choice
        }
    }

    private func changes(_ choice: Action) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedStringKey(choice.rawValue)).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(
                .isHeader)
            Text("Veyrandi changes only the local schedule. Manage payments and cancellation with the provider.")
            if choice == .delete { Text("Recorded payments stay in the book.") }
            Group {
                if choice == .pause || choice == .resume {
                    DatePicker("Start date", selection: $start, displayedComponents: .date)
                }
                if choice == .pause || choice == .cancel {
                    DatePicker("End date", selection: $end, displayedComponents: .date)
                }
            }.disabled(review != nil)
            if let review {
                LabeledContent("Status") { Text(NativeSubscriptionStatus.state(review.plan, on: today).macLabel) }
                MacSubscriptionCosts(value: review)
                if review.plan.subscription.metadata.state.isActive,
                    let day = NativeSubscriptionStatus.nextChargeIfAvailable(review.plan, after: today)
                {
                    LabeledContent("Next charge") { MacFinancialDateText(day: day) }
                }
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: review.command,
                    back: { self.review = nil }, finish: close)
            } else {
                if let issue { issue }
                HStack {
                    Button("Cancel") { action = nil }
                    Button("Review changes") { prepare(choice) }.disabled(!ledger.canSave)
                }
            }
        }
    }

    private func operation(_ choice: Action) throws -> NativeSubscriptionLifecycle {
        guard let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end)
        else { throw DomainValidationError.invalidValue("subscription dates") }
        switch choice {
        case .pause: return .pause(try .init(start: first, end: last))
        case .resume: return .resume(first)
        case .cancel: return .cancel(last)
        case .keep: return .keep
        case .restore: return .restore
        case .archive: return .archive
        case .delete: return .delete
        }
    }

    private func prepare(_ choice: Action) {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        if choice == .pause || choice == .cancel,
            let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end),
            let found = MacFormIssue.dates(start: choice == .pause ? first : last, end: last)
        {
            issue = found; return
        }
        do {
            let now = Date()
            let change = try NativeSubscriptionEditing.lifecycle(plan, action: operation(choice), at: now)
            review = try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: change, original: plan, operationID: UUID(), cutoff: today,
                    timeZoneIdentifier: TimeZone.current.identifier), read: read, deviceID: session.deviceID, at: now)
            issue = nil
        } catch { issue = MacFormIssue.failure(error) }
    }
}

struct MacSubscriptionCosts: View {
    let value: NativeSubscriptionPrepared

    var body: some View {
        if let costs = value.calculation.value {
            LabeledContent("Scheduled charges") {
                LumenMoneyText(money: costs.scheduled.target?.quantizedMoney?.money, size: .row)
            }
            LabeledContent("Normalized monthly cost") {
                LumenMoneyText(money: costs.normalizedMonthly.target?.quantizedMoney?.money, size: .row)
            }
        }
        if !value.calculation.gaps.isEmpty { Text("Some values are unavailable.") }
    }
}
