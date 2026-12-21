import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacWaitingList: View {
    let context: MacPurchaseContext
    @State private var selection: UUID?
    @State private var history = false
    @State private var failed = false
    @State private var confirm: NativePurchaseWait?

    private var items: [NativePurchaseWait] {
        context.session.book.waits.filter { history || $0.outcome == nil }.sorted { $0.endsAt < $1.endsAt }
    }

    var body: some View {
        VStack {
            Toggle("Include decisions", isOn: $history).frame(maxWidth: .infinity, alignment: .leading)
            HSplitView {
                Table(items, selection: $selection) {
                    TableColumn("Name", value: \.name)
                    TableColumn("Price") { wait in LumenMoneyText(money: wait.price, size: .row) }
                    TableColumn("Ends") { wait in Text(wait.endsAt, format: .dateTime.day().month().year()) }
                }.frame(minWidth: 360)
                Group {
                    if let wait = items.first(where: { $0.id == selection }) {
                        Form { detail(wait) }.formStyle(.grouped)
                    } else {
                        ContentUnavailableView("Waiting list", systemImage: "clock")
                    }
                }.frame(minWidth: 300)
            }
        }
        .alert("Changes were not saved", isPresented: $failed) { Button("Close", role: .cancel) {} }
        .confirmationDialog(
            "Save this purchase decision?",
            isPresented: Binding(
                get: { confirm != nil }, set: { if !$0 { confirm = nil } }), presenting: confirm
        ) { wait in Button("Confirm") { save(wait) } }
    }

    @ViewBuilder private func detail(_ wait: NativePurchaseWait) -> some View {
        Text(verbatim: wait.name).font(Font.allo(.body, weight: .medium))
        LumenMoneyText(money: wait.price, size: .card)
        if !wait.note.isEmpty { Text(verbatim: wait.note) }
        if wait.outcome == nil {
            LabeledContent("Days left") { Text(wait.daysLeft(at: Date()), format: .number) }
            Button("Wait one more day") { change(wait) { try $0.extend(days: 1) } }
            Button("Skip purchase") { decide(wait, .skipped) }
            Button("Bought without a link") { decide(wait, .bought(event: nil)) }
            Button("Remove", role: .destructive) { decide(wait, .removed) }
            links(wait)
        } else {
            switch wait.outcome {
            case .skipped:
                Text("Skipped")
                links(wait)
            case .removed: Text("Removed")
            case .bought(nil):
                Text("Bought without a link")
                links(wait)
            case .bought(.some): Text("Bought")
            case nil: EmptyView()
            }
            if canReopen(wait) {
                Button("Reopen") { change(wait) { try $0.reopen() } }
            }
        }
    }

    private func canReopen(_ wait: NativePurchaseWait) -> Bool {
        if case .bought(.some) = wait.outcome { return false }
        return wait.movedToGoal == nil && wait.outcome != nil
    }

    @ViewBuilder private func links(_ wait: NativePurchaseWait) -> some View {
        let taken = Set(
            context.session.book.waits.compactMap { other -> EntityID<LedgerEvent>? in
                if case .bought(let id) = other.outcome { return id }
                return nil
            })
        let options = NativeWaitDecisions.candidatesIfAvailable(for: wait, ledger: context.read.ledger, taken: taken)
        if !options.isEmpty {
            Section("Link purchase") {
                ForEach(options) { candidate in
                    Button {
                        decide(wait, .bought(event: candidate.event))
                    } label: {
                        HStack {
                            if let payee = candidate.payee { Text(verbatim: payee) }
                            MacFinancialDateText(day: candidate.day)
                            LumenMoneyText(money: candidate.amount, size: .row)
                        }
                    }
                }
            }
        }
    }

    private func decide(_ wait: NativePurchaseWait, _ result: NativeWaitOutcome) {
        var next = wait
        do {
            try next.decide(result, desire: nil, at: Date())
            confirm = next
        } catch { failed = true }
    }

    private func change(_ wait: NativePurchaseWait, edit: (inout NativePurchaseWait) throws -> Void) {
        var next = wait
        do { try edit(&next); save(next) } catch { failed = true }
    }

    private func save(_ wait: NativePurchaseWait) {
        Task { failed = !(await context.save(wait)) }
    }
}

struct MacPurchaseReviews: View {
    let context: MacPurchaseContext
    @State private var selection: EntityID<LedgerEvent>?
    @State private var all = false

    private var items: [NativeReviewablePurchase]? {
        let book = context.session.book
        let request = context.request
        if all {
            return NativePurchaseReviews.eligibleIfAvailable(
                ledger: context.read.ledger, book: book,
                reportingCurrency: request.currency, rates: request.preferences.activeRates, today: request.today)
        }
        return NativePurchaseReviews.dueIfAvailable(
            ledger: context.read.ledger, book: book,
            reportingCurrency: request.currency, rates: request.preferences.activeRates, today: request.today)
    }

    var body: some View {
        if let items {
            Toggle("All purchases", isOn: $all).frame(maxWidth: .infinity, alignment: .leading)
            HSplitView {
                Table(items, selection: $selection) {
                    TableColumn("Name", value: \.title)
                    TableColumn("Date") { item in MacFinancialDateText(day: item.day) }
                    TableColumn("Amount") { item in LumenMoneyText(money: item.amount, size: .row) }
                }.frame(minWidth: 380)
                Group {
                    if let item = items.first(where: { $0.id == selection }) {
                        MacPurchaseReviewEditor(context: context, item: item).id(item.event)
                    } else {
                        ContentUnavailableView("Purchase reviews", systemImage: "checklist")
                    }
                }.frame(minWidth: 304)
            }
        } else {
            Text("Unavailable")
        }
    }
}

struct MacPurchaseReviewEditor: View {
    let context: MacPurchaseContext
    let item: NativeReviewablePurchase
    @State private var answer: NativeWorthAnswer?
    @State private var reason = ""
    @State private var deadline = false
    @State private var day = Date()
    @State private var failed = false

    var body: some View {
        Form {
            Picker("Was it worth it?", selection: $answer) {
                Text("Choose").tag(NativeWorthAnswer?.none)
                Text("Worth it").tag(Optional(NativeWorthAnswer.worthIt))
                Text("Not sure").tag(Optional(NativeWorthAnswer.notSure))
                Text("Not worth it").tag(Optional(NativeWorthAnswer.notWorthIt))
            }
            TextField("Reason", text: $reason, axis: .vertical)
            Toggle("Return deadline", isOn: $deadline)
            if deadline { DatePicker("Return by", selection: $day, displayedComponents: .date) }
            Button("Save") { Task { await save() } }
            if failed { Text("Changes were not saved") }
        }.formStyle(.grouped)
            .onAppear {
                let review = context.session.book.review(for: item.event)
                answer = review.answer
                reason = review.reason
                deadline = review.returnBy != nil
                day = review.returnBy.flatMap(MacWorkDraft.date) ?? Date()
            }
    }

    private func save() async {
        guard context.valid, let event = context.read.ledger.events.first(where: { $0.id == item.event }) else {
            failed = true
            return
        }
        failed =
            !(await context.session.update { book in
                var review = book.review(for: item.event)
                review.answer = answer
                review.reason = reason
                review.answeredOn = answer == nil ? nil : context.request.today
                book.update(review)
                try NativePurchaseReviews.setReturnBy(
                    deadline ? MacFinancialDateText.localDay(day) : nil, for: event, in: &book)
            })
    }
}
