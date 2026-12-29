#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRecordOccurrencesSection: View {
        let event: EntityID<LedgerEvent>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var submission: NativeOccurrenceSubmission?
        @State private var notPrepared = false

        private var text: NativeRepeatingPaymentText {
            .init(locale: locale, hidden: hidden, figures: figures)
        }
        private var links: [NativeRecordOccurrenceLink] {
            guard let book = ledger.book else { return [] }
            return NativeOccurrenceAgenda.paymentsIfAvailable(of: event, in: book)
        }

        var body: some View {
            if !links.isEmpty {
                Section {
                    ForEach(links) { link in
                        VStack(alignment: .leading, spacing: 2) {
                            LabeledContent {
                                Text(
                                    verbatim: text.money(
                                        link.payment.amount, on: link.payment.date, estimated: false,
                                        income: link.occurrence.isIncome)
                                )
                                .foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: text.name(link.occurrence.name))
                            }
                            Text(verbatim: text.date(link.occurrence.dueDate))
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            if link.payment.coverage != nil {
                                Button {
                                    Task { await unlink(link) }
                                } label: {
                                    Text.shell("Unlink")
                                }
                                .buttonStyle(.actionCapsule)
                                .disabled(submission?.isSubmitting == true || submission?.pending != nil)
                                .accessibilityIdentifier("native.record.occurrence.unlink")
                            }
                        }
                    }
                    if notPrepared { Text.shell("Could not prepare this change. Check the account and the date.") }
                    if let failure = submission?.failure {
                        NativeOccurrenceFailure(failure: failure) {
                            Task { await submission?.retry(at: ledger.now()) }
                        } discard: {
                            Task { await submission?.clear() }
                        }
                    }
                } header: {
                    Text.shell("Plans").foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityIdentifier("native.record.occurrences")
            }
        }

        private func unlink(_ link: NativeRecordOccurrenceLink) async {
            let model = submission ?? NativeOccurrenceSubmission(ledger: ledger)
            submission = model
            guard let read = ledger.financialRead else { return }
            let prepared: NativeOccurrencePrepared
            do {
                prepared = try NativeOccurrenceCommands.unlink(
                    link.payment, of: link.occurrence, read: read,
                    stamp: .init(operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.now()))
            } catch {
                notPrepared = true
                return
            }
            notPrepared = false
            await model.submit(prepared, at: ledger.now())
        }
    }
#endif
