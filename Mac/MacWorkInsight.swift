import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacWorkInsight: View {
    let ledger: MacLedger
    let report: MacReport
    @Environment(\.amountsHidden) private var hidden
    @State private var editing = false

    var body: some View {
        MacBlock("Insight") {
            if hidden {
                Text("Work equivalent")
            } else if ledger.lifeFailed {
                Button("Retry") { Task { await ledger.loadLife() } }
            } else if let read = ledger.read, let value = ledger.dashboard, let life = ledger.life,
                value.scope == life.scope, read.basis == report.request.basis
            {
                if let input = value.workInsight {
                    MacWorkResult(ledger: ledger, input: input, read: read, life: life, request: report.request)
                }
                Button(value.workInsight == nil ? "Set up work equivalent" : "Edit work equivalent") {
                    editing = true
                }.disabled(!ledger.canSave)
                    .accessibilityIdentifier("editWorkEquivalent")
                    .sheet(isPresented: $editing) {
                        MacWorkEditor(ledger: ledger, initial: value, life: life, read: read, request: report.request)
                            .modifier(MacSheetPrivacy())
                    }
            } else {
                ProgressView()
            }
        }
        .task(id: ledger.dashboard?.scope) {
            if ledger.life == nil, !ledger.lifeFailed { await ledger.loadLife() }
        }
    }
}

struct MacWorkResult: View {
    let ledger: MacLedger
    let input: NativeOverviewWorkInsight
    let read: FinancialEngineRead
    let life: MacLife
    let request: MacReport.Request

    var body: some View {
        if case .success(let value)? = NativeWorkComparison.resolveIfAvailable(
            input, jobs: life.jobs, plans: life.book.plans, book: read.ledger, read: read),
            let result = value.calculateIfAvailable(
                read: read, cutoff: request.today, rates: request.preferences.activeRates),
            let hours = result.workHours.quantizedIfRepresentable(scale: 2)
        {
            HStack {
                Text(verbatim: value.name)
                Spacer()
                LumenMoneyText(money: value.cost, size: .row)
            }
            let estimate = hours.wasRounded || value.bases.contains { $0.earnings.currency != value.cost.currency }
            let label = hours.value.decimalValue.formatted(.number.precision(.fractionLength(0...2)))
            LabeledContent("Hours of work") {
                Text(verbatim: estimate ? "≈\u{00A0}" + label : label)
                    .monospacedDigit().accessibilityIdentifier("workHours")
            }
            .font(.body.weight(.medium))
            if ledger.hasDayCount, let session = ledger.longevity.session {
                MacLifeShare(session: session, hours: result.workHours, day: request.today)
            }
            if let fraction = result.incomePeriods?.percentIfRepresentable(scale: 2) {
                let share = (fraction.value.decimalValue / 100).formatted(.percent.precision(.fractionLength(0...2)))
                LabeledContent("Share of pay", value: share)
            }
            HStack {
                MacFinancialDateText(day: input.period.start)
                Text(verbatim: "–")
                MacFinancialDateText(day: input.period.end)
            }.font(.subheadline).foregroundStyle(.secondary)
        } else {
            Text("Check the cost, pay, hours and exchange rates.").foregroundStyle(.secondary)
        }
    }
}

struct MacWorkEditor: View {
    let ledger: MacLedger
    @State var initial: NativeOverviewState
    let life: MacLife
    let read: FinancialEngineRead
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var draft = MacWorkDraft()
    @State private var failed = false
    @State private var saving = false
    @State private var loaded = false
    @State private var removing = false

    private var current: Bool {
        !hidden && ledger.read?.basis == read.basis && ledger.dashboard == initial
            && ledger.life?.book.revision == life.book.revision && !ledger.lifeFailed && !ledger.dashboardFailed
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                if current {
                    Section("Cost") { cost }
                    Section("Pay") { earnings }
                    if let input = draft.value(locale: locale) {
                        Section("Work equivalent") {
                            MacWorkResult(ledger: ledger, input: input, read: read, life: life, request: request)
                        }
                    }
                } else {
                    Text("The book changed. Close this window and try again.")
                }
                if failed { Text("Could not save. Check the book and try again.") }
            }.formStyle(.grouped)
            HStack {
                if initial.workInsight != nil {
                    Button("Remove", role: .destructive) { removing = true }.disabled(!current || !ledger.canSave)
                        .confirmationDialog("Remove the work equivalent?", isPresented: $removing) {
                            Button("Remove", role: .destructive) { save(nil) }
                        }
                }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { if let input = draft.value(locale: locale) { save(input) } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!current || !ledger.canSave || draft.value(locale: locale) == nil)
            }.padding()
        }
        .frame(width: 480, height: 510).disabled(saving).interactiveDismissDisabled(saving)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            draft.load(initial.workInsight, currency: request.currency, locale: locale)
        }
    }

    @ViewBuilder private var cost: some View {
        Picker("Purchase", selection: $draft.choice) {
            Text("Enter a price").tag(MacWorkDraft.Choice.price)
            ForEach(life.book.plans.filter { !$0.archived && $0.estimate?.isPositive == true }) { plan in
                Text(verbatim: plan.name).tag(MacWorkDraft.Choice.plan(plan.id))
            }
            ForEach(draft.transactions(life: life, book: read.ledger), id: \.id) { event in
                let name = NativeSourceRecords.title(of: event, in: read.ledger)
                HStack {
                    if name.isEmpty { Text("Purchase record") } else { Text(verbatim: name) }
                    MacFinancialDateText(day: event.dates.financialDate)
                }.tag(MacWorkDraft.Choice.record(event.id))
            }
        }
        if draft.choice == .price {
            TextField("Name", text: $draft.name).accessibilityIdentifier("workName")
            TextField("Purchase price", text: $draft.price).accessibilityIdentifier("workPrice")
            MacCapitalCurrency(currency: $draft.costCurrency)
        }
    }

    @ViewBuilder private var earnings: some View {
        DatePicker("Start date", selection: $draft.start, displayedComponents: .date)
        DatePicker("End date", selection: $draft.end, displayedComponents: .date)
        if !life.jobs.isEmpty || draft.useJobs { Toggle("Use jobs", isOn: $draft.useJobs) }
        if draft.useJobs {
            ForEach(life.jobs.filter { !$0.archived }, id: \.id) { job in
                Toggle(
                    isOn: Binding(
                        get: { draft.jobs.contains(job.id) },
                        set: { chosen in
                            if chosen { draft.jobs.insert(job.id) } else { draft.jobs.remove(job.id) }
                        })
                ) { Text(verbatim: job.name) }
            }
            Picker("Pay", selection: $draft.pay) {
                Text("Net pay").tag(NativeWorkPayBasis.net)
                Text("Gross pay").tag(NativeWorkPayBasis.gross)
            }
            Picker("Hours", selection: $draft.source) {
                Text("Reference hours from pay terms").tag(NativeWorkHoursSource.terms)
                Text("Shifts").tag(NativeWorkHoursSource.shifts)
            }
        } else {
            TextField("Net pay", text: $draft.net).accessibilityIdentifier("workPay")
            MacCapitalCurrency(currency: $draft.payCurrency)
            TextField("Paid hours", text: $draft.hours).accessibilityIdentifier("workPaidHours")
        }
    }

    private func save(_ input: NativeOverviewWorkInsight?) {
        guard current, !saving else { return }
        saving = true
        Task {
            defer { saving = false }
            do {
                let next = try initial.replacing(workInsight: input)
                if await ledger.saveDashboard(next) { dismiss() } else { failed = true }
            } catch { failed = true }
        }
    }
}

struct MacLifeShare: View {
    let session: NativeLongevitySession
    let hours: ExactRational
    let day: FinancialDate
    @Environment(\.locale) private var locale

    var body: some View {
        if let span = session.share(ofHours: hours, on: day)?.percent {
            LabeledContent {
                Text(verbatim: percentage(span.lowerBound) + "–" + percentage(span.upperBound)).monospacedDigit()
            } label: {
                switch session.shareBase(on: day).base {
                case .allHours: Text("Share of remaining life time")
                case .freeHours: Text("Share of remaining free time")
                case .wakingHours: Text("Share of remaining waking time")
                }
            }
        }
        if let share = session.healthyShare(ofHours: hours, on: day)?.percent {
            LabeledContent("Share of remaining healthy years", value: "≈\u{00A0}" + percentage(share.lowerBound))
        }
    }

    private func percentage(_ value: ExactDecimal) -> String {
        let digits = value.canonicalString.split(separator: ".").dropFirst().first?.count ?? 0
        return (value.decimalValue / 100).formatted(.percent.locale(locale).precision(.fractionLength(digits)))
    }
}
