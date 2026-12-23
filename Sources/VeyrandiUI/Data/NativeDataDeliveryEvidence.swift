#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDataDeliveryEvidence: View {
        let records: [NativeDataDeliveryHistory]
        var body: some View {
            LumenList {
                Text.shell("Saved evidence cannot restart a file delivery or make a financial change.")
                ForEach(Array(records.enumerated()), id: \.offset) { _, record in
                    Section {
                        Text(verbatim: record.identity.artifactID.uuidString).font(
                            Font.allo(.footnote).monospacedDigit())
                        LabeledContent {
                            Text(record.identity.capturedAt, style: .date).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Captured at")
                        }
                        NativeDataDeliveryStatus(state: record.lifecycle.state)
                        ForEach(record.facts, id: \.basis.spaceID) { source in
                            NativeDataOriginalFinancialFacts(source: source)
                        }
                        NativeDataOriginalOutput(output: record.output)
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
            Text(verbatim: source.basis.spaceID.rawValue.uuidString).font(Font.allo(.footnote).monospacedDigit())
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
                        ? Localizer(locale: locale)("Account")
                        : account?.name ?? Localizer(locale: locale)("Unavailable"))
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

    private struct NativeDataOriginalOutput: View {
        let output: NativeDataDeliveryOutput
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                LabeledContent {
                    Text(output.byteCount, format: .number).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Output bytes")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("SHA-256 checksum")
                    Text(verbatim: output.checksum).font(Font.allo(.footnote).monospacedDigit()).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
#endif
