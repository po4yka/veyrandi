import SwiftUI
import VeyrandiCore
import VeyrandiPersistence

struct MacAgentReviewView: View {
    let ledger: MacLedger
    @State private var failed = false
    @State private var acting = false

    private var proposals: [NativeAgentProposal] {
        ledger.proposals.filter { $0.state == .waiting } + ledger.proposals.filter { $0.state != .waiting }.reversed()
    }

    var body: some View {
        Group {
            if proposals.isEmpty && !ledger.proposalsUnread {
                ContentUnavailableView("No changes to review", systemImage: "checklist")
            } else {
                List {
                    if ledger.proposalsUnread { Text("The proposals could not be read.") }
                    if failed { Text("The change could not be saved.") }
                    ForEach(proposals) { proposal in
                        Section { rows(proposal) }
                    }
                }
            }
        }
        .navigationTitle("Review")
    }

    @ViewBuilder private func rows(_ proposal: NativeAgentProposal) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: proposal.reason).font(.headline)
            HStack(spacing: 6) {
                Text(verbatim: proposal.agent)
                Text(proposal.createdAt, format: .dateTime.day().month().hour().minute())
            }
            .font(.callout).foregroundStyle(.secondary)
        }
        if proposal.state == .waiting, let review = ledger.review(of: proposal) {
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
        } else if proposal.state == .approved {
            Label("Approved", systemImage: "checkmark.circle")
        } else if proposal.state == .rejected {
            Label("Rejected", systemImage: "xmark.circle")
        }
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
                    lines(fields)
                }
            } else if let after {
                record("New", after)
            } else if let before {
                record("Removed", before)
            }
        case .entity(let kind, let name, let fields):
            LabeledContent {
                lines(fields)
            } label: {
                Text(label(of: kind))
                if let name { Text(verbatim: name) }
            }
        }
    }

    private func record(_ state: LocalizedStringKey, _ record: NativeAgentReviewRecord) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(state).font(.callout).foregroundStyle(.secondary).frame(width: 110, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                if let note = record.note { Text(verbatim: note) } else { Text("Record") }
                HStack(spacing: 6) {
                    if let date = Calendar(identifier: .gregorian).date(
                        from: DateComponents(
                            year: record.date.year, month: record.date.month, day: record.date.day, hour: 12))
                    {
                        Text(date, format: .dateTime.day().month().year())
                    }
                    let names = record.categories + record.tags + record.counterparties
                    ForEach(Array(names.enumerated()), id: \.offset) { _, name in
                        Text(verbatim: name)
                    }
                    if record.excluded { Text("Excluded from reports") }
                }
                .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                ForEach(Array(record.amounts.enumerated()), id: \.offset) { _, amount in
                    HStack(spacing: 6) {
                        if let account = amount.account {
                            Text(verbatim: account).font(.callout).foregroundStyle(.secondary)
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
                Text(verbatim: "\(field.path): \(field.before ?? "—") → \(field.after ?? "—")")
                    .font(.callout.monospaced())
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func label(of kind: String) -> LocalizedStringKey {
        switch kind {
        case "accounts": "Account"
        case "categories": "Category"
        case "tags": "Tag"
        default: "Item"
        }
    }
}
