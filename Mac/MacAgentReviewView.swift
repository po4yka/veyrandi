import SwiftUI
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct MacAgentReviewView: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    @State private var failed = false
    @State private var acting = false

    private var proposals: [NativeAgentProposal] {
        ledger.proposals.filter { $0.state == .waiting } + ledger.proposals.filter { $0.state != .waiting }.reversed()
    }

    private var imports: [NativeHistoryContent] {
        ledger.imports.filter { $0.state == .submitted } + ledger.imports.filter { $0.state != .submitted }.reversed()
    }

    var body: some View {
        Group {
            if ledger.reviewUnavailable {
                ContentUnavailableView {
                    Label("Could not load changes", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("Retry") { Task { await ledger.reload() } }
                }
            } else if proposals.isEmpty && imports.isEmpty {
                ContentUnavailableView("No changes to review", systemImage: "checklist")
            } else {
                List {
                    if failed { Text("The change could not be saved.") }
                    if let read = ledger.read {
                        ForEach(imports, id: \.header.id) { content in
                            MacHistoryReviewSection(
                                ledger: ledger, content: content.current(in: read.ledger), read: read)
                        }
                    }
                    ForEach(proposals) { proposal in
                        Section { rows(proposal) }
                    }
                }
            }
        }
        .navigationTitle(String(localized: LocalizedStringResource("Review", locale: locale)))
    }

    @ViewBuilder private func rows(_ proposal: NativeAgentProposal) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: proposal.reason).font(Font.allo(.body, weight: .medium))
            HStack(spacing: 6) {
                Text(verbatim: proposal.agent)
                Text(proposal.createdAt, format: .dateTime.day().month().hour().minute())
            }
            .font(Font.allo(.subheadline)).foregroundStyle(.secondary)
        }
        if proposal.state == .waiting, let read = ledger.read, proposal.book == read.ledger.spaceID.rawValue {
            MacWaitingReview(proposal: proposal, read: read) { review in
                waiting(proposal, review: review)
            }
            .id(MacReviewInput(proposal: proposal, basis: read.basis))
        } else if proposal.state == .approved {
            Label("Approved", systemImage: "checkmark.circle")
        } else if proposal.state == .rejected {
            Label("Rejected", systemImage: "xmark.circle")
        }
    }

    @ViewBuilder private func waiting(_ proposal: NativeAgentProposal, review: NativeAgentReview) -> some View {
        if review.outdated {
            Label("Outdated", systemImage: "clock.badge.exclamationmark")
                .accessibilityIdentifier("reviewOutdated")
            Text("The book no longer accepts this change, so it cannot be approved.")
                .foregroundStyle(.secondary)
        }
        ForEach(review.changes) { change($0) }
        HStack {
            if !review.outdated {
                Button("Approve") { act { try await ledger.approve(proposal) } }
                    .accessibilityIdentifier("reviewApprove")
            }
            Button("Reject", role: .destructive) { act { try await ledger.reject(proposal) } }
                .accessibilityIdentifier("reviewReject")
        }
        .disabled(acting || ledger.changingBook)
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

    @ViewBuilder private func change(_ change: NativeAgentReviewChange) -> some View {
        switch change.subject {
        case .record(let before, let after, let fields):
            if let before, let after {
                if before.active && !after.active {
                    record("Removed", before)
                } else if !before.active && after.active {
                    record("Restored", after)
                } else {
                    if before == after {
                        record("Changed", after)
                    } else {
                        record("Before", before)
                        record("After", after)
                    }
                }
            } else if let after {
                record("New", after)
            } else if let before {
                record("Removed", before)
            }
            if !fields.isEmpty {
                DisclosureGroup("Changed fields") { lines(fields) }
            }
        case .entity(let kind, let name, let fields):
            LabeledContent {
                lines(fields)
            } label: {
                Text(Self.sectionNames[kind] ?? "Other item")
                if let name { Text(verbatim: name) }
            }
        }
    }

    private func record(_ state: LocalizedStringKey, _ record: NativeAgentReviewRecord) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(state).font(Font.allo(.subheadline)).foregroundStyle(.secondary).frame(width: 110, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                if let note = record.note { Text(verbatim: note) } else { Text("Record") }
                HStack(spacing: 6) {
                    MacFinancialDateText(day: record.date)
                    let names = record.categories + record.tags + record.counterparties
                    ForEach(Array(names.enumerated()), id: \.offset) { _, name in
                        Text(verbatim: name)
                    }
                    if record.excluded { Text("Excluded from reports") }
                }
                .font(Font.allo(.footnote)).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                ForEach(Array(record.amounts.enumerated()), id: \.offset) { _, amount in
                    HStack(spacing: 6) {
                        if let account = amount.account {
                            Text(verbatim: account).font(Font.allo(.subheadline)).foregroundStyle(.secondary)
                        }
                        MacMoneyText(money: amount.money)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("reviewRecord")
    }

    private func lines(_ fields: [NativeAgentReviewField]) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            ForEach(fields, id: \.path) { field in
                Text(verbatim: "\(field.path): " + [field.before ?? "—", field.after ?? "—"].joinedByArrow(in: locale))
                    .font(Font.allo(.subheadline).monospacedDigit())
                    .accessibilityLabel(spoken(field))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func spoken(_ field: NativeAgentReviewField) -> Text {
        switch (field.before, field.after) {
        case (let before?, let after?): Text("\(field.path): from \(before) to \(after)")
        case (let before?, nil): Text("\(field.path): \(before) removed")
        case (nil, let after): Text(verbatim: "\(field.path): \(after ?? "")")
        }
    }

    private static let sectionNames: [String: LocalizedStringKey] = [
        "accounts": "Account",
        "categories": "Category",
        "tags": "Tag",
        "units": "Account currency",
        "openings": "Opening balance",
        "places": "Place",
        "rules": "Rule",
        "templates": "Template",
        "counterparties": "Payee or payer",
        "reconciliations": "Reconciliation",
        "budgets": "Budget",
        "repeatingPayments": "Repeating payment",
        "targets": "Funding target",
        "goals": "Goal",
        "debts": "Debt",
        "assets": "Asset",
        "holdings": "Asset position",
        "noncash": "Noncash position",
        "capitalSnapshots": "Capital snapshot",
    ]
}

private struct MacReviewInput: Hashable {
    let proposal: NativeAgentProposal
    let basis: CalculationReadBasis
}

private struct MacWaitingReview<Content: View>: View {
    let proposal: NativeAgentProposal
    let read: FinancialEngineRead
    @ViewBuilder let content: (NativeAgentReview) -> Content
    @State private var review: NativeAgentReview?

    var body: some View {
        Group {
            if let review { content(review) } else { ProgressView() }
        }
        .task { review = await calculateReview(proposal, in: read.ledger) }
    }

}

@concurrent private func calculateReview(_ proposal: NativeAgentProposal, in book: LedgerBook) async
    -> NativeAgentReview?
{
    guard !Task.isCancelled else { return nil }
    return NativeAgentProposalReview.review(proposal, in: book, at: Date())
}
