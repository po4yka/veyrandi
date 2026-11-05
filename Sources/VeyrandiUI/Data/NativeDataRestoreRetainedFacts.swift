#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDataRestoreRetainedFacts: View {
        let snapshot: NativeDataBookSnapshot
        var body: some View {
            Group {
                count("Accepted records", value: snapshot.source.ledger.events.count, family: "accepted")
                count(
                    "Current records",
                    value: snapshot.source.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.count,
                    family: "current")
                count("Trash groups", value: snapshot.source.ledger.trash.count, family: "trash")
                count(
                    "Retained drafts", value: snapshot.inputs.drafts.count + snapshot.inputs.planningDrafts.count,
                    family: "drafts")
                count("Pending command reviews", value: snapshot.inputs.commandReviews.count, family: "pending")
                count("Retained analysis", value: snapshot.inputs.analysis.count, family: "analysis")
                count("Attachments", value: snapshot.attachments.count, family: "attachments")
            }
        }
        private func count(_ title: LocalizedStringKey, value: Int, family: String) -> some View {
            LabeledContent {
                Text(value, format: .number).foregroundStyle(Color.primary)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.data.restore.count.\(family)")
        }
    }
#endif
