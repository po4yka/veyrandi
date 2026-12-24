import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCommitments: View {
    @Environment(\.locale) private var locale
    let context: MacPurchaseContext
    @State private var selected: UUID?

    var body: some View {
        TimelineView(.everyMinute) { tick in
            let values = commitments(at: tick.date)
            HSplitView {
                VStack(alignment: .leading) {
                    List(values, selection: $selected) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            summary(item)
                            if item.paused { Text("Paused").foregroundStyle(.secondary) }
                            if let pending = item.pending {
                                Text(pending.effectiveAt, format: .dateTime.day().month().hour().minute())
                                    .foregroundStyle(.secondary)
                            }
                        }.tag(item.id)
                    }
                    Button("New spending rule", systemImage: "plus") { selected = nil }.padding()
                }.frame(minWidth: 235)
                let item = values.first { $0.id == selected }
                MacCommitmentEditor(context: context, original: item, now: tick.date) { selected = $0 }
                    .id(item)
                    .frame(minWidth: 375)
            }
        }
    }

    private func commitments(at date: Date) -> [NativeSpendingCommitment] {
        context.session.book.commitments.compactMap { item in
            guard !item.isDeleted(at: date) else { return nil }
            var value = item
            value.settle(at: date)
            return value
        }
    }

    @ViewBuilder private func summary(_ item: NativeSpendingCommitment) -> some View {
        switch item.rule {
        case .waitAtOrAbove(let amount, let days):
            LabeledContent("Waiting period in days", value: days.formatted(.number.locale(locale)))
            MacMoneyText(money: amount)
        case .cap(let category, let period, let limit):
            if let value = context.read.ledger.catalog.categories.first(where: { $0.id == category }) {
                Text(verbatim: value.name)
            }
            LabeledContent(period == .weekly ? LocalizedStringKey("Weekly") : "Monthly") {
                MacMoneyText(money: limit)
            }
        }
    }
}

private struct MacCommitmentEditor: View {
    let context: MacPurchaseContext
    let original: NativeSpendingCommitment?
    let now: Date
    let select: (UUID?) -> Void
    @Environment(\.locale) private var locale
    @State private var category: EntityID<VeyrandiCore.Category>?
    @State private var period = NativeCapPeriod.weekly
    @State private var days = 1
    @State private var cap = false
    @State private var amount = ""
    @State private var currency: Currency?
    @State private var failed = false

    private var rule: NativeCommitmentRule? {
        guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
            money.isPositive
        else { return nil }
        if cap {
            guard let category else { return nil }
            return .cap(category: category, period: period, limit: money)
        }
        return .waitAtOrAbove(money, days: days)
    }

    var body: some View {
        Form {
            if let original { progress(original) }
            Picker("Spending rule", selection: $cap) {
                Text("Waiting period").tag(false)
                Text("Category limit").tag(true)
            }
            if cap {
                Picker("Category", selection: $category) {
                    Text("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(context.expenseCategories, id: \.id) { item in
                        Text(verbatim: item.name).tag(Optional(item.id))
                    }
                }
                Picker("Period", selection: $period) {
                    Text("Weekly").tag(NativeCapPeriod.weekly)
                    Text("Monthly").tag(NativeCapPeriod.monthly)
                }
            } else {
                Stepper(value: $days, in: NativeCommitmentRule.waitDaysRange) {
                    LabeledContent("Waiting period in days", value: days.formatted(.number.locale(locale)))
                }
            }
            TextField(cap ? LocalizedStringKey("Limit") : "From amount", text: $amount)
                .accessibilityIdentifier("commitmentAmount")
            MacCapitalCurrency(currency: $currency)
            Text("Weaker rules, pauses and removal take effect after 48 hours.").foregroundStyle(.secondary)
            actions
            if failed { Text("Changes were not saved") }
        }.formStyle(.grouped).onAppear { fill() }
    }

    @ViewBuilder private var actions: some View {
        Button("Save spending rule") {
            if let rule { Task { await change(rule) } }
        }.disabled(rule == nil).accessibilityIdentifier("commitmentSave")
        if let original {
            if let pending = original.pending {
                LabeledContent("Change takes effect") {
                    Text(pending.effectiveAt, format: .dateTime.day().month().hour().minute())
                }
                Button("Cancel pending change") {
                    Task {
                        guard context.valid, pending.effectiveAt > Date() else { failed = true; return }
                        failed = !(await context.session.update { $0.cancelPending(original.id) })
                    }
                }
            }
            if !original.paused {
                Button("Pause") { Task { await change(original.rule, paused: true) } }
            } else {
                Button("Resume") { Task { await change(original.rule) } }
            }
            Button("Remove", role: .destructive) { Task { await change(nil) } }
        }
    }

    @ViewBuilder private func progress(_ item: NativeSpendingCommitment) -> some View {
        if case .cap = item.rule, !item.paused {
            if let status = NativeCommitments.capStatusIfAvailable(
                item, at: now, read: context.read, rates: context.request.preferences.activeRates,
                today: context.request.today)
            {
                MacPeriodText(period: status.period)
                if case .value(let spent) = status.spent {
                    LabeledContent("Spent") { MacMoneyText(money: spent) }
                } else {
                    Text("Some exchange rates are missing.")
                }
                if let left = status.left { LabeledContent("Left") { MacMoneyText(money: left) } }
                if let over = status.over { LabeledContent("Over") { MacMoneyText(money: over) } }
                if let over = status.forecastOver {
                    LabeledContent("Forecast over limit") { MacMoneyText(money: over) }
                }
            } else {
                Text("Report unavailable")
            }
        }
    }

    private func fill() {
        currency = context.request.currency
        guard let original else { return }
        let money: Money
        switch original.rule {
        case .waitAtOrAbove(let value, let wait):
            money = value
            days = wait
        case .cap(let id, let length, let value):
            cap = true
            money = value
            category = id
            period = length
        }
        currency = money.currency
        amount = LocalizedMoneyInput.text(money, locale: locale)
    }

    private func change(_ value: NativeCommitmentRule?, paused: Bool = false) async {
        guard context.valid else { failed = true; return }
        let id = original?.id ?? UUID()
        failed =
            !(await context.session.update { book in
                if original != nil {
                    book.change(id, to: value, paused: paused, at: Date())
                } else if let value {
                    book.commitments.append(.init(id: id, rule: value))
                }
            })
        if !failed { select(id) }
    }
}

extension MacPurchaseContext {
    var expenseCategories: [VeyrandiCore.Category] {
        read.ledger.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income }
    }
}
