#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeShoppingEstimateSection: View {
        let list: NativeShoppingList
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            let estimate = NativeShoppingEstimate.ifAvailable(list)
            Section {
                NativeLifeMoneyRow(
                    title: "Basket estimate", value: estimate?.total, missing: "Estimate incomplete",
                    identifier: "native.life.list.estimate",
                    time: estimate?.total.flatMap { figures.text($0, on: today, as: .cost, estimated: false) })
                if let estimate, estimate.total == nil {
                    NativeLifeMoneyRow(
                        title: "Known subtotal", value: estimate.knownSubtotal, identifier: "native.life.list.known",
                        time: figures.text(estimate.knownSubtotal, on: today, as: .cost, estimated: false))
                    ForEach(list.items.filter { estimate.unknownPrices.contains($0.id) }) { item in
                        LabeledContent {
                            Text.shell("Price unknown").foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            LumenWords(verbatim: NativeNameMask.name(item.name, hidden: hidden))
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

    struct NativeShoppingItemRow: View {
        let item: NativeShoppingItem
        var disabled = false
        let toggle: () -> Void
        let edit: () -> Void
        let remove: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette

        var body: some View {
            Button(action: toggle) {
                HStack(spacing: 12) {
                    Image(systemName: item.inBasket ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(item.inBasket ? AnyShapeStyle(.tint) : AnyShapeStyle(Lumen.secondaryInk))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        LumenWords(verbatim: NativeNameMask.name(item.name, hidden: hidden)).foregroundStyle(
                            Color.primary)
                        LumenWords(
                            verbatim: item.quantity.decimalValue.formatted(.number.locale(locale)) + " " + item.unit
                        )
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        if textSize.isAccessibilitySize { price }
                    }
                    if !textSize.isAccessibilitySize {
                        Spacer(minLength: 8)
                        price.fixedSize()
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(Text.shell(item.inBasket ? "In basket" : "Not in basket"))
            .accessibilityAction(named: Text.shell("Edit item"), edit)
            .accessibilityAction(named: Text.shell("Remove item"), remove)
            .swipeActions {
                Button(role: .destructive, action: remove) { Text.shell("Remove item") }.tint(ShellTint.destructive)
                Button(action: edit) { Text.shell("Edit item") }.tint(ShellTint.solid(for: palette))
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
                    Text.shell("Amounts are hidden").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                } else {
                    LumenWords(verbatim: Localizer(locale: locale).money(price)).monospacedDigit()
                        .foregroundStyle(Color.primary)
                }
            } else {
                Text.shell("Price unknown").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct NativeShoppingHistorySection: View {
        let list: NativeShoppingList
        let root: RootDestination
        let reverse: (NativeShoppingCheckout) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            Section {
                ForEach(list.checkouts.reversed()) { checkout in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: NativePlanText.day(checkout.date, locale: locale))
                        state(checkout.state).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                    .accessibilityElement(children: .combine)
                    NativeLifeMoneyRow(
                        title: "Actual checkout", value: checkout.amount,
                        time: figures.text(checkout.amount, on: checkout.date, as: .cost, estimated: false))
                    NativeLifeMoneyRow(
                        title: "Retained estimate", value: checkout.estimate, missing: "Estimate incomplete",
                        time: checkout.estimate.flatMap {
                            figures.text($0, on: checkout.date, as: .cost, estimated: false)
                        })
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: root, spaceID: ledger.spaceID.rawValue, eventID: checkout.eventID.rawValue)
                    ) {
                        Text.shell("Purchase record")
                    }
                    if checkout.state == .recorded {
                        Button(role: .destructive) {
                            reverse(checkout)
                        } label: {
                            Text.shell("Reverse checkout")
                        }
                        .buttonStyle(.actionCapsule)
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
