#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewWorkInsightEditor: View {
        private enum SaveFailure: Equatable { case validation, save }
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
        @State private var failure: SaveFailure?
        @State private var initialized = false
        @State private var editRevision: Revision?
        @FocusState private var focused: String?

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
                if failure == .validation {
                    Text.shell(
                        "Check the name, currencies, nonnegative price, positive earnings and hours, and date order."
                    )
                    .accessibilityIdentifier("native.overview.insight.error")
                }
                if failure == .save {
                    Text.shell("The insight could not be saved. Your inputs are kept.")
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
                            editRevision = current.revision; failure = nil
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
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    if let identifier = focused {
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier(identifier + ".done")
                    }
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .disabled(content?.isSaving != false)
                    .accessibilityIdentifier("native.overview.insight.save")
                }
            }
            .onAppear { initializeInputs() }
            .accessibilityIdentifier("native.overview.insight.editor")
            .interactiveDismissDisabled()
        }

        private var fields: some View {
            Group {
                Section {
                    NativeOverviewPrivateField(
                        title: "Name", text: $name, identifier: "native.overview.insight.name", focus: $focused)
                    NativeInvestmentFieldLayout {
                        Text.shell("Price currency code").fixedSize(horizontal: false, vertical: true)
                        TextField(text: $currencyCode) { Text.shell("Price currency code") }
                            .textInputAutocapitalization(.characters).autocorrectionDisabled()
                            .accessibilityLabel(Text.shell("Price currency code"))
                    }
                    NativeOverviewPrivateField(
                        title: "Purchase price", text: $cost, identifier: "native.overview.insight.cost",
                        focus: $focused,
                        decimal: true)
                    NativeInvestmentFieldLayout {
                        Text.shell("Earnings currency code").fixedSize(horizontal: false, vertical: true)
                        TextField(text: $payCurrencyCode) { Text.shell("Earnings currency code") }
                            .textInputAutocapitalization(.characters).autocorrectionDisabled()
                            .accessibilityLabel(Text.shell("Earnings currency code"))
                    }
                    NativeOverviewPrivateField(
                        title: "Net earnings", text: $pay, identifier: "native.overview.insight.pay", focus: $focused,
                        decimal: true)
                    NativeOverviewPrivateField(
                        title: "Paid hours", text: $hours, identifier: "native.overview.insight.paidHours",
                        focus: $focused, decimal: true)
                    DatePicker(selection: $start, displayedComponents: .date) { Text.shell("From date") }
                    DatePicker(selection: $end, displayedComponents: .date) { Text.shell("Through date") }
                } footer: {
                    inputFooter
                }
            }
        }

        private var inputFooter: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("Based on your supplied net earnings and paid hours.")
                Text.shell(
                    "Use net earnings and paid hours from the same period. Saving these inputs records no income.")
            }
            .foregroundStyle(OverviewColors.secondaryLabel)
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
            failure = nil
            guard let content, let editRevision else { failure = .save; return }
            guard let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end) else {
                failure = .validation; return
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
                    failure = .save
                }
            } catch { failure = .validation }
        }
    }

    enum NativeOverviewInputText {
        static func number(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
        }
    }
#endif
