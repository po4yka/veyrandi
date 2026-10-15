#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDataDeliveryEvidence: View {
        let records: [NativeDataDeliveryHistory]
        var body: some View {
            List {
                Text.shell("Retained evidence cannot resume a file or execute a financial change.")
                ForEach(Array(records.enumerated()), id: \.offset) { _, record in
                    Section {
                        Text(verbatim: record.identity.artifactID.uuidString).font(.footnote.monospaced())
                        LabeledContent {
                            Text(record.identity.capturedAt, style: .date)
                        } label: {
                            Text.shell("Captured at")
                        }
                        NativeDataDeliveryStatus(state: record.lifecycle.state)
                        ForEach(record.facts, id: \.basis.spaceID) { source in
                            NativeDataOriginalFinancialFacts(source: source)
                        }
                        NavigationLink {
                            NativeDataOriginalBytes(output: record.output)
                        } label: {
                            Text.shell("Inspect original file bytes")
                        }
                    }
                }
            }
            .navigationTitle(Text.shell("Prepared file history"))
        }
    }

    private struct NativeDataOriginalFinancialFacts: View {
        let source: FinancialEngineRead
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            Text(verbatim: source.basis.spaceID.rawValue.uuidString).font(.caption.monospaced())
            ForEach(source.ledger.openings, id: \.id) { opening in
                VStack(alignment: .leading, spacing: 8) {
                    name(opening.accountUnit)
                    day(opening.date)
                    LabeledContent {
                        amount(opening.amount)
                    } label: {
                        Text.shell("Opening balance")
                    }
                }
            }
            ForEach(source.ledger.events, id: \.id) { event in
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Record")
                    day(event.dates.financialDate)
                    if !hidden, let note = event.content.note { Text(verbatim: note) }
                    ForEach(event.movements, id: \.id) { movement in
                        name(movement.accountUnit)
                        amount(movement.amount)
                    }
                }
            }
        }
        private func name(_ reference: ScopedReference<AccountUnit>) -> some View {
            let unit = source.ledger.units.first { $0.id == reference.id }
            let account = source.ledger.accounts.first { $0.id == unit?.account.id }
            return VStack(alignment: .leading) {
                Text(
                    verbatim: hidden
                        ? String(localized: "Account", bundle: .module)
                        : account?.name ?? String(localized: "Unavailable", bundle: .module))
                if let unit { Text(verbatim: unit.currency.code) }
            }
        }
        @ViewBuilder private func day(_ date: FinancialDate) -> some View {
            if let value = NativeFinancialDay.display(date) { Text(value, style: .date) }
        }
        @ViewBuilder private func amount(_ value: Money) -> some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
            }
        }
    }

    private struct NativeDataOriginalBytes: View {
        let output: NativeDataDeliveryOutput
        @Environment(\.amountsHidden) private var hidden
        @State private var offset = 0
        private let pageSize = 256
        private var end: Int { min(offset + pageSize, output.bytes.count) }
        private var hex: String {
            output.bytes[offset..<end].map { String(format: "%02x", $0) }.joined(separator: " ")
        }
        var body: some View {
            List {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    LabeledContent {
                        Text(output.bytes.count, format: .number)
                    } label: {
                        Text.shell("Output bytes")
                    }
                    LabeledContent {
                        Text(verbatim: "\(offset + 1)–\(end)")
                    } label: {
                        Text.shell("Byte range")
                    }
                    Text(verbatim: hex).font(.body.monospaced()).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        offset = max(0, offset - pageSize)
                    } label: {
                        Text.shell("Previous bytes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(offset == 0)
                    Button {
                        offset = end
                    } label: {
                        Text.shell("Next bytes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(end == output.bytes.count)
                }
            }
            .navigationTitle(Text.shell("Original file bytes"))
        }
    }
#endif
