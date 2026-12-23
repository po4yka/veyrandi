import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct MacPurchaseDecisions: View {
    let ledger: MacLedger
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @State private var session: NativePurchaseSession?
    @State private var page = 0
    @State private var failed = false
    @State private var loading = true

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("Purchase decisions", selection: $page) {
                    Text("Check a purchase").tag(0)
                    Text("Waiting list").tag(1)
                    Text("Purchase reviews").tag(2)
                    Text("Earnings").tag(3)
                    Text("Spending rules").tag(4)
                    Text("Challenges").tag(5)
                    Text("Purchase patterns").tag(6)
                    Text("Purchase settings").tag(7)
                }.pickerStyle(.menu).fixedSize().accessibilityIdentifier("purchasePage")
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if loading {
                ProgressView()
            } else if let session, session.loaded, let read = ledger.read,
                read.basis.spaceID == request.basis.spaceID && read.basis.principal == request.basis.principal
            {
                let context = MacPurchaseContext(ledger: ledger, session: session, read: read, request: request)
                Group {
                    switch page {
                    case 0: MacPurchaseCheck(context: context) { page = 1 }
                    case 1: MacWaitingList(context: context)
                    case 2: MacPurchaseReviews(context: context)
                    case 3: MacEarningBasis(context: context)
                    case 4: MacCommitments(context: context)
                    case 5: MacChallenges(context: context)
                    case 6: MacPurchasePatterns(context: context)
                    default: MacPurchaseSettings(context: context)
                    }
                }.disabled(session.isSaving || !ledger.canSave)
            } else if failed {
                Button("Retry") { Task { await load() } }
            } else {
                Text("Unavailable")
            }
        }
        .padding().frame(minWidth: 760, idealWidth: 940, minHeight: 465, idealHeight: 570)
        .task { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        guard let store = ledger.store, let repository = ledger.repository,
            let book = ledger.books.first(where: { $0.spaceID == request.basis.spaceID })
        else { failed = true; return }
        do {
            let source = try SwiftDataPurchaseDecisionStore(
                storeURL: book.storeURL(.purchases, in: store.root), spaceID: book.spaceID, ledger: repository)
            let value = NativePurchaseSession(store: source, inbox: nil, spaceID: book.spaceID.rawValue)
            await value.load()
            await ledger.loadLife()
            guard ledger.repository === repository, !ledger.lifeFailed else { failed = true; return }
            session = value
            failed = value.failed
        } catch { failed = true }
    }
}

@MainActor
struct MacPurchaseContext {
    let ledger: MacLedger
    let session: NativePurchaseSession
    let read: FinancialEngineRead
    let request: MacReport.Request

    var valid: Bool {
        ledger.canSave && ledger.read?.basis == read.basis && read.basis.spaceID == request.basis.spaceID
            && read.basis.principal == request.basis.principal
    }

    func save(_ wait: NativePurchaseWait, installment: NativePlan? = nil) async -> Bool {
        guard valid, let life = ledger.life, let device = ledger.session?.deviceID,
            life.scope.accepts(read), !session.isSaving
        else { return false }
        return await session.holdingSave {
            let now = Date()
            let context = NativePlanFundingContext(
                cutoff: request.today, timeZoneIdentifier: request.zone.identifier, deviceID: device, at: now)
            var command: LedgerCommand?
            let saved = await ledger.updateLife(life) { book in
                if let installment { try NativePurchasePlans.adopt(installment, in: &book, at: now) }
                command = try NativePurchasePlans.sync(wait, in: &book, read: read, context: context)
            }
            guard saved, valid else { return false }
            if let command, !(await ledger.apply(in: read, prepare: { _, _ in command })) { return false }
            return await session.update { book in
                if let index = book.waits.firstIndex(where: { $0.id == wait.id }) {
                    book.waits[index] = wait
                } else {
                    book.waits.append(wait)
                }
            }
        }
    }
}

struct MacEarningBasis: View {
    let context: MacPurchaseContext
    @Environment(\.locale) private var locale
    @State private var job: EntityID<Job>?
    @State private var currency: Currency?
    @State private var rate = ""
    @State private var failed = false
    @State private var saved = false
    @State private var loaded = false

    var body: some View {
        Form {
            Picker("Job", selection: $job) {
                Text("Manual rate").tag(EntityID<Job>?.none)
                ForEach(context.ledger.life?.jobs.filter { !$0.archived } ?? []) { value in
                    Text(verbatim: value.name).tag(Optional(value.id))
                }
            }
            if job == nil {
                MacCapitalCurrency(currency: $currency)
                TextField("Net pay per hour", text: $rate)
            }
            Button("Save") { Task { await save() } }
            if failed { Text("Changes were not saved") }
            if saved { Text("Saved") }
        }.formStyle(.grouped)
            .onChange(of: rate) { saved = false }
            .onChange(of: currency) { saved = false }
            .onChange(of: job) { saved = false }
            .onAppear {
                guard !loaded else { return }
                let settings = context.session.book.settings
                currency = settings.payPerHour?.currency ?? context.request.currency
                rate = MacLifeInput(locale: locale).text(settings.payPerHour?.amount)
                job = settings.payJob
                loaded = true
            }
    }

    private func save() async {
        guard context.valid, let currency else { return }
        saved = await context.session.update { book in
            let money = job == nil ? try MacLifeInput(locale: locale).money(rate, currency) : nil
            guard money?.isPositive ?? true else { throw DomainValidationError.invalidValue("earnings") }
            book.settings.payPerHour = money
            book.settings.payJob = job
        }
        failed = !saved
    }
}
