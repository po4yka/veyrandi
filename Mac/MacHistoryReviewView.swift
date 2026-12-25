import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct MacHistoryReviewSection: View {
    let ledger: MacLedger
    let content: NativeHistoryContent
    let read: FinancialEngineRead
    @State private var decision: NativeHistoryDecision
    @State private var review: NativeHistoryImportReview?
    @State private var reviewed: MacHistoryInput?
    @State private var unavailable = false
    @State private var acting = false
    @State private var failed = false
    @State private var removing = false

    init(ledger: MacLedger, content: NativeHistoryContent, read: FinancialEngineRead) {
        self.ledger = ledger
        self.content = content
        self.read = read
        _decision = State(initialValue: NativeHistoryDecision(state: .submitted, resolvedAt: Date()))
    }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("History import").fontWeight(.medium)
                HStack(spacing: 8) {
                    Text(verbatim: content.header.agent)
                    if let date = content.header.submittedAt {
                        Text(date, format: .dateTime.day().month().hour().minute())
                    }
                }
                .font(Font.allo(.subheadline)).foregroundStyle(.secondary)
            }
            switch content.state {
            case .approved, .partlyAdded, .added:
                if content.state == .added {
                    Label("Added", systemImage: "checkmark.circle")
                } else if content.state == .partlyAdded {
                    Label("Partly added", systemImage: "circle.lefthalf.filled")
                } else {
                    Label("Approved", systemImage: "checkmark")
                }
                if failed { Text("The change could not be saved.") }
                if content.state != .added {
                    Button("Continue") { act { try await ledger.add(content) } }
                        .accessibilityIdentifier("historyContinue")
                        .disabled(acting || ledger.changingBook)
                }
                Button("Remove", role: .destructive) { removing = true }
                    .accessibilityIdentifier("historyRemove")
                    .disabled(acting || ledger.changingBook)
            case .removed: Label("Removed", systemImage: "trash")
            case .rejected: Label("Rejected", systemImage: "xmark.circle")
            case .open, .submitted:
                if let review {
                    summary(review)
                    ForEach(review.rows) { MacHistoryRow(row: $0, categories: review.categories, decision: $decision) }
                } else if unavailable {
                    Text("The import could not be read.")
                } else {
                    ProgressView()
                }
            }
        }
        .confirmationDialog("Remove this import?", isPresented: $removing) {
            Button("Remove", role: .destructive) { act { try await ledger.remove(content) } }
        } message: {
            if content.state != .approved {
                Text("Its records move to the trash. You can restore them for 30 days.")
            }
        }
        .task(id: input) {
            guard content.state == .submitted else { return }
            if review != nil {
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            }
            let input = input
            let result = await calculateHistoryReview(content, decision: input.decision, book: read.ledger)
            guard !Task.isCancelled else { return }
            review = result
            reviewed = input
            unavailable = result == nil
        }
    }

    @ViewBuilder private func summary(_ review: NativeHistoryImportReview) -> some View {
        if let first = review.first, let last = review.last {
            LabeledContent("Period") {
                HStack(spacing: 4) {
                    MacFinancialDateText(day: first)
                    Text(verbatim: "–")
                    MacFinancialDateText(day: last)
                }
            }
        }
        LabeledContent("Rows to add") {
            Text("\(review.included) of \(review.rows.count)").monospacedDigit()
        }
        .accessibilityIdentifier("historyIncluded")
        if !review.capital.isEmpty {
            LabeledContent("Capital values") { Text(review.capital.count, format: .number) }
            ForEach(review.capital, id: \.date) { MacHistoryCapital(snapshot: $0) }
        }
        ForEach(review.sources) { source($0) }
        ForEach(Array(review.totals.enumerated()), id: \.offset) { _, total in
            LabeledContent {
                MacMoneyText(money: total.kind == "expense" ? total.money.negated() : total.money)
            } label: {
                if total.kind == "transfer" {
                    Text("Transfers")
                } else if let category = total.category {
                    Text(verbatim: category)
                } else {
                    Text("No category")
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("historyTotal")
        }
        if failed { Text("The change could not be saved.") }
        HStack {
            Button("Approve") { act { try await ledger.approve(content, decision: approval(review)) } }
                .accessibilityIdentifier("historyApprove")
                .disabled(reviewed != input || (review.included == 0 && review.capital.isEmpty))
            Button("Reject", role: .destructive) { act { try await ledger.reject(content) } }
                .accessibilityIdentifier("historyReject")
            if reviewed != input { ProgressView().controlSize(.small) }
        }
        .disabled(acting || ledger.changingBook)
    }

    private func source(_ source: NativeHistoryImportReview.Source) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Toggle(
                isOn: Binding(
                    get: { !decision.excludedSources.contains(source.label) },
                    set: { included in
                        if included {
                            decision.excludedSources.remove(source.label)
                        } else {
                            decision.excludedSources.insert(source.label)
                        }
                    })
            ) { Text(verbatim: source.label) }
            .labelsHidden()
            .accessibilityLabel(Text("Add \(source.label)"))
            .accessibilityIdentifier("historySource")
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: source.label)
                HStack(spacing: 8) {
                    Text(verbatim: source.account)
                    Text(Self.kindNames[source.kind] ?? "Other")
                    Text("\(source.rows) rows")
                    switch source.balance {
                    case .unavailable: Text("No balance check")
                    case .explained: Text("Balance matches")
                    case .difference(let money):
                        Text("Balance differs by")
                        MacMoneyText(money: money)
                    }
                }
                .font(Font.allo(.footnote)).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("historySourceRow")
    }

    private var input: MacHistoryInput {
        MacHistoryInput(id: content.header.id, state: content.state, decision: decision, basis: read.basis)
    }

    private func approval(_ review: NativeHistoryImportReview) -> NativeHistoryDecision {
        var approval = decision
        approval.excludedRows.formUnion(review.rows.filter { $0.state == .possibleDuplicate }.map(\.id))
        return approval
    }

    private func act(_ action: @escaping () async throws -> Void) {
        acting = true
        Task {
            do {
                try await action()
                failed = false
            } catch {
                failed = true
                await ledger.reload()
            }
            acting = false
        }
    }

    private static let kindNames: [LedgerEventImport.SourceKind: LocalizedStringKey] = [
        .statement: "Statement", .message: "Message", .receipt: "Receipt", .other: "Other",
    ]
}

private struct MacHistoryCapital: View {
    let snapshot: NativeHistoryImportReview.Capital

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                MacFinancialDateText(day: snapshot.date)
                Text(verbatim: snapshot.currency.code)
            }
            .font(Font.allo(.subheadline)).foregroundStyle(.secondary)
            if let assets = snapshot.assets {
                LabeledContent("Assets") { MacMoneyText(money: assets) }
            }
            if let liabilities = snapshot.liabilities {
                LabeledContent("Liabilities") { MacMoneyText(money: liabilities) }
            }
            if let netWorth = snapshot.netWorth {
                LabeledContent("Net worth") { MacMoneyText(money: netWorth) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("historyCapital")
    }
}

private struct MacHistoryRow: View {
    let row: NativeHistoryImportReview.Row
    let categories: [NativeHistoryImportReview.Category]
    @Binding var decision: NativeHistoryDecision
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Toggle(isOn: include) { Text(verbatim: row.payee ?? row.note ?? "") }
                .labelsHidden()
                .disabled(row.state == .notAddable || decision.excludedSources.contains(row.source))
                .accessibilityLabel(Text("Add \(row.payee ?? row.note ?? row.source)"))
                .accessibilityIdentifier("historyInclude")
            details
            Spacer()
            if row.kind != "transfer" {
                if row.categoryInferred { Text("Inferred").font(Font.allo(.footnote)).foregroundStyle(.secondary) }
                Picker("Category", selection: category) {
                    Text("No category").tag("")
                    ForEach(categories.filter { $0.kinds.contains(row.kind) || $0.id == row.category }) {
                        Text(verbatim: $0.name).tag($0.id)
                    }
                }
                .labelsHidden()
                .fixedSize()
                .accessibilityIdentifier("historyCategory")
            }
            MacMoneyText(money: row.kind == "expense" ? row.money.negated() : row.money)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("historyRow")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let name = row.payee ?? row.note { Text(verbatim: name) } else { Text("Record") }
            HStack(spacing: 8) {
                if let date = row.date { MacFinancialDateText(day: date) }
                if let target = row.toAccount {
                    Text(verbatim: [row.account, target].joinedByArrow(in: locale))
                        .accessibilityLabel(Text("Transfer from \(row.account) to \(target)"))
                } else {
                    Text(verbatim: row.account)
                }
                Text(verbatim: row.source)
                if row.state == .possibleDuplicate || row.kept {
                    if let match = row.match {
                        Text("Possible duplicate of \(match)")
                    } else {
                        Text("Possible duplicate")
                    }
                }
                if row.includedByAgent { Text("Included by the agent") }
                if row.state == .notAddable { Text("Cannot be added") }
            }
            .font(Font.allo(.footnote)).foregroundStyle(.secondary)
            if let opening = row.conflictingOpening {
                HStack(spacing: 4) {
                    Text("Record date must precede the opening date")
                    MacFinancialDateText(day: opening)
                }
                .font(Font.allo(.footnote)).foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
            }
            if let quote = row.quote {
                Text(verbatim: quote).font(Font.allo(.footnote)).foregroundStyle(.secondary).lineLimit(2)
            }
        }
    }

    private var category: Binding<String> {
        Binding(get: { row.category }, set: { decision.categories[row.id] = $0 })
    }

    private var include: Binding<Bool> {
        Binding(
            get: {
                if decision.excludedRows.contains(row.id) || decision.excludedSources.contains(row.source) {
                    return false
                }
                if row.state == .notAddable { return false }
                if decision.includedRows.contains(row.id) { return true }
                return row.state == .included
            },
            set: { included in
                if included {
                    if decision.excludedRows.remove(row.id) == nil { decision.includedRows.insert(row.id) }
                } else {
                    if decision.includedRows.remove(row.id) == nil { decision.excludedRows.insert(row.id) }
                }
            })
    }
}

private struct MacHistoryInput: Hashable {
    let id: UUID
    let state: NativeHistoryImport.State
    let decision: NativeHistoryDecision
    let basis: CalculationReadBasis
}

@concurrent private func calculateHistoryReview(
    _ content: NativeHistoryContent, decision: NativeHistoryDecision, book: LedgerBook
) async -> NativeHistoryImportReview? {
    guard !Task.isCancelled else { return nil }
    do {
        return try NativeHistoryImportReview(content, decision: decision, book: book)
    } catch {
        NativeFailureLog.record("mac history review", error)
        return nil
    }
}
