import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPurchaseSettings: View {
    let context: MacPurchaseContext
    @Environment(\.locale) private var locale
    @State private var spending = ""
    @State private var saving = ""
    @State private var savings = ""
    @State private var withdrawal = ""
    @State private var real = ""
    @State private var currency: Currency?
    @State private var issue: Text?
    @State private var saved = false

    var body: some View {
        Form {
            Section("Financial independence") {
                MacCapitalCurrency(currency: $currency)
                TextField("Yearly spending", text: $spending)
                TextField("Yearly saving", text: $saving)
                TextField("Current savings", text: $savings)
                TextField("Withdrawal rate (%)", text: $withdrawal)
                TextField("Real return (%)", text: $real)
                if let inputs = context.session.book.settings.independence {
                    scenario(inputs)
                }
                HStack {
                    Button("Save scenario") { Task { await save() } }
                    if context.session.book.settings.independence != nil {
                        Button("Remove scenario", role: .destructive) { Task { await remove() } }
                    }
                }
                if let issue { issue }
                if saved { Text("Saved") }
            }
            MacWaitTiers(context: context)
        }
        .formStyle(.grouped)
        .onAppear { fill() }
        .onChange(of: [spending, saving, savings, withdrawal, real, currency?.code ?? ""]) { saved = false }
    }

    @ViewBuilder private func scenario(_ inputs: NativeIndependenceInputs) -> some View {
        switch IndependenceEngine.scenario(inputs.scenario) {
        case .success(let value):
            if let target = Int64(exactly: value.target.rounded(.up)) {
                LabeledContent("Savings target") {
                    LumenMoneyText(
                        money: Money(ExactDecimal(integer: target), currency: inputs.currency),
                        size: .row, estimated: true)
                }
            }
            LabeledContent("Years to target") {
                Text(value.years, format: .number.precision(.fractionLength(0...2)))
            }
        case .failure:
            Text("The target is out of reach with these assumptions.")
        }
    }

    private func fill() {
        guard let value = context.session.book.settings.independence else {
            currency = context.request.currency
            return
        }
        currency = value.currency
        spending = LocalizedMoneyInput.text(value.spending, locale: locale)
        saving = LocalizedMoneyInput.text(value.saving, locale: locale)
        savings = LocalizedMoneyInput.text(value.savings, locale: locale)
        withdrawal = value.withdrawalPercent.decimalValue.formatted(
            .number.locale(locale).precision(.fractionLength(0...4)))
        real = value.realReturnPercent.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...4)))
    }

    private func save() async {
        saved = false
        guard context.valid else { issue = Text("The book changed. Reopen the editor."); return }
        guard let currency else { issue = Text("Choose a currency in Currency."); return }
        let checks: [(String, Text, Bool)] = [
            (spending, Text("Yearly spending"), true), (saving, Text("Yearly saving"), true),
            (savings, Text("Current savings"), true),
        ]
        if let problem = checks.lazy.compactMap({ text, label, zero in
            MacFormIssue.amount(text, in: label, currency: currency, locale: locale, allowsZero: zero)
        }).first {
            issue = problem
            return
        }
        guard
            let rate = NativeLocalizedDecimalInput.value(
                withdrawal, maximumFractionDigits: 4, localeIdentifier: locale.identifier)
        else { issue = Text("Enter a number in Withdrawal rate (%)."); return }
        guard
            let growth = NativeLocalizedDecimalInput.value(
                real, maximumFractionDigits: 4, localeIdentifier: locale.identifier)
        else { issue = Text("Enter a number in Real return (%)."); return }
        guard let spent = LocalizedMoneyInput.money(spending, currency: currency, locale: locale),
            let savedYear = LocalizedMoneyInput.money(saving, currency: currency, locale: locale),
            let held = LocalizedMoneyInput.money(savings, currency: currency, locale: locale)
        else { issue = Text("The change could not be saved."); return }
        saved = await context.session.update {
            $0.settings.independence = try NativeIndependenceInputs(
                spending: spent, saving: savedYear, savings: held, withdrawalPercent: rate, realReturnPercent: growth)
        }
        issue = saved ? nil : Text("The change could not be saved.")
    }

    private func remove() async {
        guard context.valid else { issue = Text("The book changed. Reopen the editor."); return }
        guard await context.session.update({ $0.settings.independence = nil }) else {
            issue = Text("The change could not be saved.")
            return
        }
        spending = ""
        saving = ""
        savings = ""
        withdrawal = ""
        real = ""
        issue = nil
        saved = false
    }
}

struct MacWaitTiers: View {
    struct Tier: Identifiable {
        let id = UUID()
        var from = ""
        var days = 1
    }

    let context: MacPurchaseContext
    @Environment(\.locale) private var locale
    @State private var rows = [Tier]()
    @State private var failed = false

    var body: some View {
        Section("Waiting periods") {
            LabeledContent("Reporting currency", value: context.request.currency.code)
            ForEach($rows) { $row in
                HStack {
                    TextField("From amount", text: $row.from)
                    Stepper(value: $row.days, in: 1...365) {
                        LabeledContent("Days", value: row.days.formatted(.number.locale(locale)))
                    }
                    Button("Remove", systemImage: "minus.circle") { rows.removeAll { $0.id == row.id } }
                        .labelStyle(.iconOnly)
                }
            }
            HStack {
                Button("Add threshold") { rows.append(Tier()) }.disabled(rows.count >= 12)
                Button("Restore defaults") { fill(.standard) }
                Button("Save waiting periods") { Task { await save() } }
            }
            if failed {
                Text("Use distinct positive thresholds. Waiting periods must not decrease as the price rises.")
            }
        }.onAppear { fill(context.session.book.settings.waitTiers) }
    }

    private func fill(_ value: NativeWaitTiers) {
        rows = value.rows.map {
            Tier(
                from: $0.from.decimalValue.formatted(
                    .number.locale(locale).grouping(.never).precision(.fractionLength(0...128))), days: $0.days)
        }
    }

    private func save() async {
        let values = rows.compactMap { row -> NativeWaitTiers.Row? in
            guard let amount = LocalizedMoneyInput.money(row.from, currency: context.request.currency, locale: locale)
            else { return nil }
            return .init(from: amount.amount, days: row.days)
        }
        guard context.valid, values.count == rows.count, let tiers = NativeWaitTiers.ifValid(rows: values) else {
            failed = true
            return
        }
        failed = !(await context.session.update { $0.settings.waitTiers = tiers })
        if !failed { fill(tiers) }
    }
}
