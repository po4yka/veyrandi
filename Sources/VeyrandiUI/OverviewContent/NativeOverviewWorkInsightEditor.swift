#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewWorkInsightEditor: View {
        private enum SaveFailure: Equatable { case validation, save }
        enum CostChoice: Hashable { case none, plan(UUID), record(EntityID<LedgerEvent>), price }
        enum EarningsChoice: Hashable { case jobs, entered }
        let original: NativeOverviewWorkInsight?
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOwnLifeSession) private var own
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var costChoice = CostChoice.none
        @State private var earningsChoice = EarningsChoice.jobs
        @State private var jobs: Set<EntityID<Job>> = []
        @State private var pay = NativeWorkPayBasis.net
        @State private var source = NativeWorkHoursSource.terms
        @State private var name = ""
        @State private var currencyCode = "EUR"
        @State private var payCurrencyCode = "EUR"
        @State private var cost = ""
        @State private var earnings = ""
        @State private var hours = ""
        @State private var start: Date
        @State private var end: Date
        @State private var failure: SaveFailure?
        @State private var initialized = false
        @State private var editRevision: Revision?
        @FocusState private var focused: String?

        init(original: NativeOverviewWorkInsight?, now: Date) {
            self.original = original
            _start = State(initialValue: now)
            _end = State(initialValue: now)
        }

        var body: some View { NavigationStack { editor } }

        private var editor: some View {
            LumenForm {
                if !writable {
                    Text.shell("Read-only space. Ask the owner for access to edit comparison inputs.")
                        .accessibilityIdentifier("native.overview.insight.readOnly")
                }
                if hidden {
                    Text.shell("Amounts are hidden")
                    Button {
                        shell.setAmountsHidden(false)
                    } label: {
                        Text.shell("Show amounts")
                    }
                }
                Group {
                    costSection
                    earningsSection
                    Section {
                        DatePicker(selection: $start, displayedComponents: .date) { Text.shell("From date") }
                        DatePicker(selection: $end, displayedComponents: .date) { Text.shell("Through date") }
                    } footer: {
                        footer
                    }
                }
                .disabled(!writable)
                failureRows
            }
            .accessibilityIdentifier("native.overview.insight.editor")
            .navigationTitle(Text.shell("Work equivalent"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .onAppear { initializeInputs() }
            .interactiveDismissDisabled(writable)
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell(writable ? "Cancel" : "Done")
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
                if writable {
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
        }

        @ViewBuilder private var failureRows: some View {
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

        private var footer: some View {
            VStack(alignment: .leading, spacing: 4) {
                if !shell.capturedSpace.isPersonal {
                    Text.shell("Uses your own jobs and pay").accessibilityIdentifier("native.overview.insight.own")
                }
                Text.shell("Work equivalents are estimates. Saving these inputs records no income.")
            }
            .foregroundStyle(OverviewColors.secondaryLabel)
        }

        private var ownJobs: [NativeJob] { own?.book?.jobs.filter { !$0.archived } ?? [] }
        private var pricedPlans: [NativePlan] {
            life?.book?.plans.filter { !$0.archived && $0.estimate.map { $0.isPositive } == true } ?? []
        }
        private var records: [LedgerEvent] {
            guard let book = ledger.book else { return [] }
            var bought: [EntityID<LedgerEvent>] = []
            for plan in life?.book?.plans ?? [] {
                if case .bought(let event)? = plan.wishlist { bought.append(event) }
            }
            for wait in purchases?.book.waits ?? [] {
                if case .bought(let event?)? = wait.outcome { bought.append(event) }
            }
            return NativeWorkComparison.records(bought, in: book)
        }
        private var costUnavailable: Bool {
            switch costChoice {
            case .plan(let id): !pricedPlans.contains { $0.id == id }
            case .record(let id): !records.contains { $0.id == id }
            case .none, .price: false
            }
        }
    }

    extension NativeOverviewWorkInsightEditor {
        private var costSection: some View {
            Section {
                Picker(selection: $costChoice) {
                    Text.shell("Choose a cost").tag(CostChoice.none)
                    ForEach(pricedPlans) { Text(verbatim: $0.name).tag(CostChoice.plan($0.id)) }
                    if let book = ledger.book {
                        ForEach(records, id: \.id) { event in
                            Group {
                                let title = NativeSourceRecords.title(of: event, in: book)
                                if title.isEmpty { Text.shell("Purchase record") } else { Text(verbatim: title) }
                            }
                            .tag(CostChoice.record(event.id))
                        }
                    }
                    if costUnavailable {
                        Text.shell("Unavailable purchase").tag(costChoice)
                    }
                    Text.shell("Enter a price").tag(CostChoice.price)
                } label: {
                    Text.shell("Cost")
                }
                .accessibilityIdentifier("native.overview.insight.costSource")
                if costUnavailable {
                    Text.shell("The selected purchase is unavailable.")
                        .accessibilityIdentifier("native.overview.insight.unavailable")
                }
                if costChoice == .price {
                    NativeOverviewPrivateField(
                        title: "Name", text: $name, identifier: "native.overview.insight.name", focus: $focused)
                    codeField("Price currency code", text: $currencyCode)
                    NativeOverviewPrivateField(
                        title: "Purchase price", text: $cost, identifier: "native.overview.insight.cost",
                        focus: $focused, decimal: true)
                }
            }
        }

        private var earningsSection: some View {
            Section {
                Picker(selection: $earningsChoice) {
                    Text.shell("Your jobs").tag(EarningsChoice.jobs)
                    Text.shell("Entered earnings").tag(EarningsChoice.entered)
                } label: {
                    Text.shell("Earnings")
                }
                .accessibilityIdentifier("native.overview.insight.earningsSource")
                if earningsChoice == .entered {
                    codeField("Earnings currency code", text: $payCurrencyCode)
                    NativeOverviewPrivateField(
                        title: "Net earnings", text: $earnings, identifier: "native.overview.insight.pay",
                        focus: $focused, decimal: true)
                    NativeOverviewPrivateField(
                        title: "Paid hours", text: $hours, identifier: "native.overview.insight.paidHours",
                        focus: $focused, decimal: true)
                } else if ownJobs.isEmpty {
                    Text.shell("Add a job in Life tools to use its pay and shifts.")
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.overview.insight.noJob")
                } else {
                    ForEach(ownJobs) { job in
                        Toggle(isOn: selection(job.id)) { Text(verbatim: job.name) }
                            .accessibilityIdentifier("native.overview.insight.job.\(job.id.rawValue.uuidString)")
                    }
                    Picker(selection: $pay) {
                        Text.shell("Net pay").tag(NativeWorkPayBasis.net)
                        Text.shell("Gross pay").tag(NativeWorkPayBasis.gross)
                    } label: {
                        Text.shell("Pay")
                    }
                    .accessibilityIdentifier("native.overview.insight.payBasis")
                    Picker(selection: $source) {
                        Text.shell("Reference hours from pay terms").tag(NativeWorkHoursSource.terms)
                        Text.shell("Shifts in these dates").tag(NativeWorkHoursSource.shifts)
                    } label: {
                        Text.shell("Hours")
                    }
                    .accessibilityIdentifier("native.overview.insight.hoursSource")
                }
            }
        }

        private func codeField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
            NativeInvestmentFieldLayout {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
                TextField(text: text) {
                    Text.shell(title).foregroundStyle(Lumen.secondaryInk)
                }
                .textInputAutocapitalization(.characters).autocorrectionDisabled()
                .accessibilityLabel(Text.shell(title))
            }
        }

        private func selection(_ id: EntityID<Job>) -> Binding<Bool> {
            Binding {
                jobs.contains(id)
            } set: {
                if $0 { jobs.insert(id) } else { jobs.remove(id) }
            }
        }

        private func initializeInputs() {
            guard !initialized else { return }
            initialized = true
            editRevision = content?.value?.revision
            let today = ledger.financialDay(referenceDate)
            let inputs =
                original
                ?? today.flatMap {
                    NativeWorkComparison.inputs(
                        saved: nil, plans: life?.book?.plans ?? [], jobs: own?.book?.jobs ?? [], today: $0)
                }
            guard let inputs else { return }
            start = NativeFinancialDay.display(inputs.period.start) ?? start
            end = NativeFinancialDay.display(inputs.period.end) ?? end
            switch inputs.cost {
            case nil: costChoice = .none
            case .plan(let id): costChoice = .plan(id)
            case .record(let id): costChoice = .record(id)
            case .price(let title, let amount):
                costChoice = .price; name = title; currencyCode = amount.currency.code
                cost = NativeOverviewInputText.number(amount.amount, locale: locale)
            }
            switch inputs.earnings {
            case .jobs(let ids, let basis, let hoursSource):
                earningsChoice = .jobs; jobs = Set(ids); pay = basis; source = hoursSource
            case .entered(let netPay, let paidHours):
                earningsChoice = .entered; payCurrencyCode = netPay.currency.code
                earnings = NativeOverviewInputText.number(netPay.amount, locale: locale)
                hours = NativeOverviewInputText.number(paidHours, locale: locale)
            }
        }

        private func code(_ text: String) throws -> Currency {
            try Currency(code: text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
        }

        private func inputs() throws -> NativeOverviewWorkInsight {
            guard let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end) else {
                throw DomainValidationError.invalidValue("work dates")
            }
            let chosenCost: NativeWorkCost? =
                switch costChoice {
                case .none: nil
                case .plan(let id): .plan(id)
                case .record(let id): .record(id)
                case .price:
                    .price(
                        name: name,
                        amount: try LocalizedMoneyInput.parse(cost, currency: try code(currencyCode), locale: locale))
                }
            let chosenEarnings: NativeWorkEarnings =
                switch earningsChoice {
                case .jobs: .jobs(ownJobs.map(\.id).filter { jobs.contains($0) }, pay: pay, hours: source)
                case .entered:
                    .entered(
                        netPay: try LocalizedMoneyInput.parse(
                            earnings, currency: try code(payCurrencyCode), locale: locale),
                        paidHours: try NativeLocalizedDecimalInput.parse(
                            hours, maximumFractionDigits: 6, localeIdentifier: locale.identifier))
                }
            return try .init(cost: chosenCost, earnings: chosenEarnings, period: .init(start: first, end: last))
        }

        private func save() async {
            failure = nil
            guard let content, let editRevision else { failure = .save; return }
            let work: NativeOverviewWorkInsight
            do { work = try inputs() } catch { failure = .validation; return }
            if await content.saveWorkInsight(work, expectedRevision: editRevision) {
                dismiss()
            } else {
                failure = .save
            }
        }
    }

    enum NativeOverviewInputText {
        static func number(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
        }
    }
#endif
