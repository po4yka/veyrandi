#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRefundAllocationsSection: View {
        let initial: LedgerEvent
        let book: LedgerBook
        let currency: Currency
        let received: Money?
        @Binding var purchases: [NativeRefundPurchaseInput]
        @Binding var allowExcess: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                ForEach($purchases) { $row in
                    NativeTransactionRow(event: row.event)
                    amount($row.received, currency: currency, id: "native.record.refund.coverage.\(row.id.rawValue)")
                    if let original = row.event.components.first(where: { $0.purpose == .expense })?.amount.currency,
                        original != currency
                    {
                        amount($row.covered, currency: original, id: "native.record.refund.original.\(row.id.rawValue)")
                    }
                    Button(role: .destructive) {
                        purchases.removeAll { $0.id == row.id }
                    } label: {
                        Text.shell("Remove")
                    }
                    .buttonStyle(.actionCapsule)
                }
                if !purchases.isEmpty, let remainder {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(remainder)).monospacedDigit().fittedFigure()
                    } label: {
                        Text.shell("For the original purchase")
                    }
                }
                if !purchases.isEmpty || !candidates.isEmpty {
                    NavigationLink {
                        NativeRefundPurchasePicker(candidates: candidates) {
                            purchases.append(.init(event: $0))
                        }
                    } label: {
                        Text.shell("Add purchase")
                    }
                    .disabled(candidates.isEmpty)
                    .accessibilityIdentifier("native.record.refund.addPurchase")
                }
                Toggle(isOn: $allowExcess) { Text.shell("Allow over-refund") }
            } header: {
                Text.shell("Purchases")
            }
        }

        private var candidates: [LedgerEvent] {
            let used = Set(purchases.map(\.id)).union([initial.id])
            return book.events.filter { !used.contains($0.id) && NativePurchaseRefund.canRefund($0) }
        }

        private var remainder: Money? {
            guard let received else { return nil }
            var left = received
            for part in purchases {
                guard let amount = LocalizedMoneyInput.money(part.received, currency: currency, locale: locale),
                    let next = left.subtractingIfAvailable(amount)
                else { return nil }
                left = next
            }
            return left
        }

        private func amount(_ binding: Binding<String>, currency: Currency, id: String) -> some View {
            LabeledContent {
                TextField(text: binding) { Text(verbatim: currency.code).foregroundStyle(Lumen.secondaryInk) }
                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(id)
            } label: {
                Text(verbatim: currency.code)
            }
        }
    }

    private struct NativeRefundPurchasePicker: View {
        let candidates: [LedgerEvent]
        let select: (LedgerEvent) -> Void
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            LumenList {
                ForEach(candidates, id: \.id) { event in
                    Button {
                        select(event)
                        dismiss()
                    } label: {
                        NativeTransactionRow(event: event)
                    }
                    .accessibilityIdentifier("native.record.refund.choice.\(event.id.rawValue)")
                }
            }
            .navigationTitle(Text.shell("Add purchase"))
        }
    }
#endif
