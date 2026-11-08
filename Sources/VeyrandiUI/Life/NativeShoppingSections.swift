#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The basket estimate. When an item in the basket has no price, the known subtotal and the gaps show instead.
    struct NativeShoppingEstimateSection: View {
        let list: NativeShoppingList

        var body: some View {
            let estimate = try? NativeShoppingEstimate(list)
            Section {
                NativeLifeMoneyRow(
                    title: "Basket estimate", value: estimate?.total, missing: "Estimate incomplete",
                    identifier: "native.life.list.estimate")
                if let estimate, estimate.total == nil {
                    NativeLifeMoneyRow(
                        title: "Known subtotal", value: estimate.knownSubtotal, identifier: "native.life.list.known")
                    ForEach(list.items.filter { estimate.unknownPrices.contains($0.id) }) { item in
                        LabeledContent {
                            Text.shell("Price unknown")
                        } label: {
                            Text(verbatim: item.name)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            } header: {
                if estimate?.total == nil { Text.shell("Basket basis") }
            } footer: {
                Text.shell("Only items in the basket count. The estimate records nothing.")
            }
        }
    }

    /// One item: a tap puts it in the basket or takes it out. Edit and Remove are swipe, menu, and VoiceOver
    /// actions.
    struct NativeShoppingItemRow: View {
        let item: NativeShoppingItem
        /// True while a save runs, so a second tap is not lost.
        var disabled = false
        let toggle: () -> Void
        let edit: () -> Void
        let remove: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Button(action: toggle) {
                HStack(spacing: 12) {
                    Image(systemName: item.inBasket ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(item.inBasket ? Color.accentColor : Color.secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: item.name).foregroundStyle(Color.primary)
                        Text(verbatim: item.quantity.decimalValue.formatted(.number.locale(locale)) + " " + item.unit)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    price.fixedSize()
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text.shell(item.inBasket ? "In basket" : "Not in basket"))
            .accessibilityAction(named: Text.shell("Edit item"), edit)
            .accessibilityAction(named: Text.shell("Remove item"), remove)
            .swipeActions {
                Button(role: .destructive, action: remove) { Text.shell("Remove item") }
                Button(action: edit) { Text.shell("Edit item") }
            }
            .contextMenu {
                Button(action: edit) { Text.shell("Edit item") }
                Button(role: .destructive, action: remove) { Text.shell("Remove item") }
            }
            .disabled(disabled)
            .accessibilityIdentifier("native.life.item.\(item.id.uuidString)")
        }

        @ViewBuilder private var price: some View {
            if let price = item.unitPrice {
                if hidden {
                    Text.shell("Amounts are hidden").font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text(verbatim: Localizer(locale: locale).money(price)).monospacedDigit()
                        .foregroundStyle(Color.primary)
                }
            } else {
                Text.shell("Price unknown").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    /// Recorded and reversed checkouts, newest first, each with its source record, retained estimate, and state.
    struct NativeShoppingHistorySection: View {
        let list: NativeShoppingList
        let root: RootDestination
        let reverse: (NativeShoppingCheckout) -> Void
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            Section {
                ForEach(list.checkouts.reversed()) { checkout in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: NativeLifeFormat.day(checkout.date))
                        state(checkout.state).font(.footnote).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    NativeLifeMoneyRow(title: "Actual checkout", value: checkout.amount)
                    NativeLifeMoneyRow(
                        title: "Retained estimate", value: checkout.estimate, missing: "Estimate incomplete")
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: root, spaceID: ledger.spaceID.rawValue, eventID: checkout.eventID.rawValue)
                    ) {
                        Text.shell("Source record")
                    }
                    if checkout.state == .recorded {
                        Button(role: .destructive) {
                            reverse(checkout)
                        } label: {
                            Text.shell("Reverse checkout").frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("native.life.checkout.reverse").nativeWriteControl()
                    }
                }
            } header: {
                Text.shell("Checkout history")
            }
        }

        private func state(_ state: NativeShoppingCheckout.State) -> Text {
            switch state {
            case .pending: Text.shell("The checkout save status is unknown.")
            case .recorded: Text.shell("Recorded")
            case .reversed(let reason, _): Text.shell("Reversed: \(reason)")
            }
        }
    }
#endif
