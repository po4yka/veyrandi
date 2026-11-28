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
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var job: EntityID<Job>?
        @State private var noShifts = false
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
            LumenForm {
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
            .accessibilityIdentifier("native.overview.insight.editor")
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
            .interactiveDismissDisabled()
        }

        private var jobs: [NativeJob] { life?.book?.jobs.filter { !$0.archived } ?? [] }
        private var pricedPlans: [NativePlan] {
            life?.book?.plans.filter { !$0.archived && $0.estimate.map { $0.isPositive } == true } ?? []
        }
    }

    extension NativeOverviewWorkInsightEditor {
        private var ownInputs: some View {
            Section {
                if !pricedPlans.isEmpty {
                    Menu {
                        ForEach(pricedPlans) { plan in
                            Button {
                                useCost(of: plan)
                            } label: {
                                Text(verbatim: plan.name)
                            }
                        }
                    } label: {
                        Text.shell("Cost from a plan")
                    }
                    .accessibilityIdentifier("native.overview.insight.plan")
                }
                if jobs.isEmpty {
                    Text.shell("Add a job in Life tools to use its pay and shifts.")
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.overview.insight.noJob")
                } else {
                    Picker(selection: $job) {
                        Text.shell("None").tag(EntityID<Job>?.none)
                        ForEach(jobs) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    } label: {
                        Text.shell("Job")
                    }
                    .accessibilityIdentifier("native.overview.insight.job")
                    Button {
                        usePay()
                    } label: {
                        Text.shell("Use the pay and shifts of these dates")
                    }
                    .disabled(job == nil)
                    .accessibilityIdentifier("native.overview.insight.useJob")
                    if noShifts {
                        Text.shell("This job has no shifts in these dates. Choose other dates or add a shift.")
                            .accessibilityIdentifier("native.overview.insight.noShifts")
                    }
                }
            } footer: {
                Text.shell("Uses your own jobs and pay")
            }
        }

        private func useCost(of plan: NativePlan) {
            guard let estimate = plan.estimate else { return }
            name = plan.name
            currencyCode = estimate.currency.code
            cost = NativeOverviewInputText.number(estimate.amount, locale: locale)
        }

        private func usePay() {
            noShifts = false
            guard let chosen = jobs.first(where: { $0.id == job }), let read = ledger.financialRead,
                let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end),
                let period = FinancialDateRange(checkedStart: first, end: last)
            else { noShifts = true; return }
            let earnings: NativeWorkComparison.Earnings
            do {
                earnings = try NativeWorkComparison.earnings(job: chosen, period: period, read: read)
            } catch {
                NativeFailureLog.record("overview work pay lookup", error)
                noShifts = true
                return
            }
            switch earnings {
            case .value(let netPay, let paidHours, _):
                payCurrencyCode = netPay.currency.code
                pay = NativeOverviewInputText.number(netPay.amount, locale: locale)
                hours = NativeOverviewInputText.number(paidHours, locale: locale)
            case .noShifts: noShifts = true
            }
        }

        private var fields: some View {
            Group {
                ownInputs
                Section {
                    NativeOverviewPrivateField(
                        title: "Name", text: $name, identifier: "native.overview.insight.name", focus: $focused)
                    NativeInvestmentFieldLayout {
                        Text.shell("Price currency code").fixedSize(horizontal: false, vertical: true)
                        TextField(text: $currencyCode) {
                            Text.shell("Price currency code").foregroundStyle(Lumen.secondaryInk)
                        }
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                        .accessibilityLabel(Text.shell("Price currency code"))
                    }
                    NativeOverviewPrivateField(
                        title: "Purchase price", text: $cost, identifier: "native.overview.insight.cost",
                        focus: $focused,
                        decimal: true)
                    NativeInvestmentFieldLayout {
                        Text.shell("Earnings currency code").fixedSize(horizontal: false, vertical: true)
                        TextField(text: $payCurrencyCode) {
                            Text.shell("Earnings currency code").foregroundStyle(Lumen.secondaryInk)
                        }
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
            guard let original else {
                if let plan = life?.book.flatMap({ NativeWorkComparison.defaultCost($0.plans) }) { useCost(of: plan) }
                return
            }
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
