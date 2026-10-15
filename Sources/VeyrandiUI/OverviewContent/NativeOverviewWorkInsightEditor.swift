#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewWorkInsightEditor: View {
        let original: NativeOverviewWorkInsight?
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name: String
        @State private var currencyCode: String
        @State private var payCurrencyCode: String
        @State private var cost: String
        @State private var pay: String
        @State private var hours: String
        @State private var start: Date
        @State private var end: Date
        @State private var rejected = false
        @State private var initialized = false
        @State private var editRevision: Revision?

        init(original: NativeOverviewWorkInsight?) {
            self.original = original
            _name = State(initialValue: original?.name ?? "")
            _currencyCode = State(initialValue: original?.cost.currency.code ?? "EUR")
            _payCurrencyCode = State(initialValue: original?.netPay.currency.code ?? "EUR")
            _cost = State(initialValue: ""); _pay = State(initialValue: ""); _hours = State(initialValue: "")
            _start = State(initialValue: original.flatMap { NativeFinancialDay.display($0.period.start) } ?? Date())
            _end = State(initialValue: original.flatMap { NativeFinancialDay.display($0.period.end) } ?? Date())
        }

        var body: some View { NavigationStack { editor } }

        private var editor: some View {
            Form {
                if hidden {
                    Text.shell("Amounts are hidden")
                    Button {
                        shell.setAmountsHidden(false)
                    } label: {
                        Text.shell("Show amounts")
                    }
                }
                fields
                if rejected {
                    Text.shell(
                        "The insight could not be saved. Check the name, positive earnings, paid hours and dates."
                    )
                    .accessibilityIdentifier("native.overview.insight.error")
                    Button {
                        Task { await content?.load() }
                    } label: {
                        Text.shell("Reload saved Overview")
                    }
                    if let current = content?.value, current.revision != editRevision {
                        NavigationLink {
                            NativeOverviewWorkInsightDetail()
                        } label: {
                            Text.shell("Review saved insight")
                        }
                        Button {
                            editRevision = current.revision; rejected = false
                        } label: {
                            Text.shell("Use current version for these inputs")
                        }
                    }
                }
            }
            .navigationTitle(Text.shell("Work equivalent"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Cancel")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(content?.isSaving != false)
                    .accessibilityIdentifier("native.overview.insight.save")
                }
            }
            .onAppear { initializeInputs() }
            .accessibilityIdentifier("native.overview.insight.editor")
        }

        private var fields: some View {
            Group {
                Section {
                    NativeOverviewPrivateField(title: "Name", text: $name, identifier: "native.overview.insight.name")
                    TextField(text: $currencyCode) { Text.shell("Price currency code") }
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    NativeOverviewPrivateField(
                        title: "Purchase price", text: $cost, identifier: "native.overview.insight.cost", decimal: true)
                    TextField(text: $payCurrencyCode) { Text.shell("Earnings currency code") }
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    NativeOverviewPrivateField(
                        title: "Net earnings", text: $pay, identifier: "native.overview.insight.pay", decimal: true)
                    NativeOverviewPrivateField(
                        title: "Paid hours", text: $hours, identifier: "native.overview.insight.paidHours",
                        decimal: true)
                    DatePicker(selection: $start, displayedComponents: .date) { Text.shell("From date") }
                    DatePicker(selection: $end, displayedComponents: .date) { Text.shell("Through date") }
                } footer: {
                    Text.shell(
                        "Use net earnings and paid hours from the same period. Saving these inputs records no income.")
                }
            }
        }

        private func initializeInputs() {
            guard !initialized else { return }
            initialized = true
            editRevision = content?.value?.revision
            guard let original else { return }
            cost = NativeOverviewInputText.number(original.cost.amount, locale: locale)
            pay = NativeOverviewInputText.number(original.netPay.amount, locale: locale)
            hours = NativeOverviewInputText.number(original.paidHours, locale: locale)
        }

        private func save() async {
            guard let content, let editRevision,
                let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end)
            else {
                rejected = true; return
            }
            do {
                let currency = try Currency(
                    code: currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
                let earningsCurrency = try Currency(
                    code: payCurrencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
                let work = try NativeOverviewWorkInsight(
                    name: name, cost: LocalizedMoneyInput.parse(cost, currency: currency, locale: locale),
                    netPay: LocalizedMoneyInput.parse(pay, currency: earningsCurrency, locale: locale),
                    paidHours: NativeLocalizedDecimalInput.parse(
                        hours, maximumFractionDigits: 6, localeIdentifier: locale.identifier),
                    period: .init(start: first, end: last))
                if await content.saveWorkInsight(work, expectedRevision: editRevision) {
                    dismiss()
                } else {
                    rejected = true
                }
            } catch { rejected = true }
        }
    }

    enum NativeOverviewInputText {
        static func number(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
        }
    }
#endif
