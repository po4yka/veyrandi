#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The `Plans` section of a record page: the planned payments that this record pays. The section is absent when
    /// the record pays none.
    struct NativeRecordOccurrencesSection: View {
        let event: EntityID<LedgerEvent>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var submission: NativeOccurrenceSubmission?

        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }
        private var links: [NativeRecordOccurrenceLink] {
            guard let book = ledger.book else { return [] }
            return (try? NativeOccurrenceAgenda.payments(of: event, in: book)) ?? []
        }

        var body: some View {
            if !links.isEmpty {
                Section {
                    ForEach(links) { link in
                        VStack(alignment: .leading, spacing: 2) {
                            LabeledContent {
                                Text(verbatim: text.money(link.payment.amount))
                            } label: {
                                Text(verbatim: text.name(link.occurrence.name))
                            }
                            Text(verbatim: text.date(link.occurrence.dueDate))
                                .font(.footnote).foregroundStyle(.secondary)
                            if link.payment.coverage != nil {
                                Button {
                                    Task { await unlink(link) }
                                } label: {
                                    Text.shell("Unlink")
                                }
                                .buttonStyle(.borderless)
                                .disabled(submission?.isSubmitting == true)
                                .accessibilityIdentifier("native.record.occurrence.unlink")
                            }
                        }
                    }
                    if let failure = submission?.failure {
                        Text.shell(
                            failure == .unknownOutcome
                                ? "The save outcome is unknown. Retry the original command or check its outcome."
                                : "Could not save. Your entries remain available.")
                        Button {
                            Task { await submission?.retry(at: Date()) }
                        } label: {
                            Text.shell("Retry")
                        }
                    }
                } header: {
                    Text.shell("Plans")
                }
                .accessibilityIdentifier("native.record.occurrences")
            }
        }

        private func unlink(_ link: NativeRecordOccurrenceLink) async {
            let model = submission ?? NativeOccurrenceSubmission(ledger: ledger)
            submission = model
            guard let read = ledger.financialRead,
                let prepared = try? NativeOccurrenceCommands.unlink(
                    link.payment, of: link.occurrence, read: read,
                    stamp: .init(operationID: UUID(), deviceID: ledger.deviceID, instant: Date()))
            else { return }
            await model.submit(prepared, at: Date())
        }
    }
#endif
