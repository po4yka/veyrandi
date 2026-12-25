#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCapitalMissingValues: View {
        let capital: NativeOverviewCapital
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var price: PriceRoute?
        @State private var rate: RateRoute?

        private struct PriceRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentPriceInput
        }

        private struct RateRoute: Identifiable {
            let id: String
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(capital.missing, id: \.self) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        cause(item).font(Font.allo(.subheadline)).fixedSize(horizontal: false, vertical: true)
                        action(item)
                    }
                    .accessibilityElement(children: .contain)
                }
            }
            .sheet(item: $price) { route in
                NativeInvestmentPriceForm(input: route.input, original: nil, locale: locale)
            }
            .sheet(item: $rate) { route in NativeOverviewCurrencySheet(addRate: true, sources: [route.id]) }
        }

        private func shown(_ name: String) -> String { NativeNameMask.name(name, hidden: hidden) }

        private func cause(_ item: NativeCapitalMissing) -> Text {
            switch item {
            case .price(_, let name): Text.shell("No price: \(shown(name))")
            case .rate(let currency): Text.shell("No rate: \(currency.code)")
            case .opening(_, let name): Text.shell("No opening balance: \(shown(name))")
            case .value(_, let name): Text.shell("No amount: \(shown(name))")
            }
        }

        @ViewBuilder private func action(_ item: NativeCapitalMissing) -> some View {
            switch item {
            case .price(let holding, _):
                Button {
                    openPrice(holding)
                } label: {
                    Text.shell("Add price")
                }
                .buttonStyle(.actionCapsule).nativeWriteControl()
                .accessibilityIdentifier("native.capital.missing.price.\(holding.rawValue)")
            case .rate(let currency):
                Button {
                    rate = .init(id: currency.code)
                } label: {
                    Text.shell("Add rate")
                }
                .buttonStyle(.actionCapsule).nativeWriteControl()
                .accessibilityIdentifier("native.capital.missing.rate.\(currency.code)")
            case .opening(let unit, let name):
                Button {
                    shell.open(.accountUnit(root: root, spaceID: ledger.spaceID.rawValue, unitID: unit.rawValue))
                } label: {
                    Text.shell("Open \(shown(name))")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.capital.missing.opening.\(unit.rawValue)")
            case .value(let id, let name):
                if let route = route(id) {
                    Button {
                        shell.open(route)
                    } label: {
                        Text.shell("Open \(shown(name))")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.capital.missing.value.\(id)")
                }
            }
        }

        private func route(_ id: String) -> ShellRoute? {
            let space = ledger.spaceID.rawValue
            guard let position = (capital.assets + capital.liabilities).first(where: { $0.id == id }) else {
                return nil
            }
            if let debt = position.debtID { return .debt(root: root, spaceID: space, debtID: debt.rawValue) }
            if let noncash = position.noncashID {
                return .noncash(root: root, spaceID: space, positionID: noncash.rawValue)
            }
            if let holding = position.holdingID {
                return .investment(root: root, spaceID: space, positionID: holding.rawValue)
            }
            if let unit = position.accountUnitID {
                return .accountUnit(root: root, spaceID: space, unitID: unit.rawValue)
            }
            return nil
        }

        private func openPrice(_ holding: EntityID<AssetPosition>) {
            guard let book = ledger.book, let cutoff = ledger.financialDay(referenceDate),
                let plan = book.capital.holdings.first(where: { $0.position.id == holding }),
                let asset = book.capital.assets.first(where: { $0.asset.id == plan.position.asset.id }),
                let input = NativeInvestmentPriceInput.value(source: asset, cutoff: cutoff, editing: nil)
            else { return }
            price = .init(input: input)
        }
    }
#endif
