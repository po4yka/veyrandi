#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The lead of Capital: the net worth with its state and date, the action that completes it, the balance bar,
    /// the Assets and Liabilities figures, and the history. It reads the same projection as Overview.
    struct NativeCapitalLead: View {
        let snapshot: NativeOverviewSnapshot?
        let failed: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var selection: FinancialDate?
        @State private var basisPresented = false
        @State private var addingRate = false

        var body: some View {
            if let snapshot {
                Section { content(snapshot) }
                    .sheet(isPresented: $addingRate) { NativeOverviewCurrencySheet(addRate: true) }
            } else if failed {
                Section { Text.shell("Unavailable").accessibilityIdentifier("native.capital.lead.unavailable") }
            } else {
                Section { ProgressView().frame(maxWidth: .infinity) }
            }
        }

        @ViewBuilder private func content(_ snapshot: NativeOverviewSnapshot) -> some View {
            let capital = snapshot.capital
            VStack(alignment: .leading, spacing: 12) {
                hero(capital, currency: snapshot.query.reportingCurrency)
                state(capital)
                NativeNetWorthSentence(capital: capital, period: snapshot.query.period)
                if capital.netWorth == nil { completion(capital) }
                NativeCapitalBalanceBar(
                    shares: NativeCapitalBalanceShares(
                        assets: capital.assetTotal, liabilities: capital.liabilityTotal, netWorth: capital.netWorth),
                    isIncomplete: capital.assetTotal == nil || capital.liabilityTotal == nil || capital.netWorth == nil)
                HStack(alignment: .firstTextBaseline, spacing: 24) {
                    figure("Assets", capital.assetTotal, estimated: capital.isEstimated)
                    figure("Liabilities", capital.liabilityTotal, estimated: false)
                }
            }
            .padding(.vertical, 4)
            NativeNetWorthHistoryChart(
                history: .init(points: capital.monthly, today: snapshot.query.today),
                currency: snapshot.query.reportingCurrency, selection: $selection,
                showList: { shell.open(ledger.spaceID.overviewRoute(.capitalHistory)) },
                showSnapshot: { shell.open(ledger.spaceID.overviewRoute(.capitalSnapshot($0))) })
        }

        @ViewBuilder private func hero(_ capital: NativeOverviewCapital, currency: Currency) -> some View {
            if hidden {
                // The figure has no value to read, so VoiceOver says why instead of the symbol and the dots.
                HeroFigure(.hidden(currency))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text.shell("Amounts are hidden"))
                    .accessibilityIdentifier("native.capital.netWorth")
            } else if let worth = capital.netWorth {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if capital.isEstimated { Text(verbatim: "≈").font(.title).accessibilityHidden(true) }
                    HeroFigure(.amount(worth), signed: false)
                }
                // VoiceOver reads the amount in words, as the net worth history does, not the symbol and the digits.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(worth, estimated: capital.isEstimated)))
                .accessibilityIdentifier("native.capital.netWorth")
            } else {
                Text(verbatim: "—").font(.largeTitle.bold()).accessibilityLabel(Text.shell("Unavailable"))
                    .accessibilityIdentifier("native.capital.netWorth")
            }
        }

        private func spoken(_ worth: Money, estimated: Bool) -> String {
            NativeNetWorthHistorySpeech.amount(worth, estimated: estimated, locale: locale)
        }

        private func state(_ capital: NativeOverviewCapital) -> some View {
            HStack(spacing: 6) {
                Text.shell("Net worth")
                if capital.netWorth == nil || capital.isEstimated {
                    Text(verbatim: "·").accessibilityHidden(true)
                    Text.shell(capital.netWorth == nil ? "Incomplete" : "Estimate").fontWeight(.semibold)
                        .accessibilityIdentifier("native.capital.state")
                    Button {
                        basisPresented = true
                    } label: {
                        Image(systemName: "info.circle").accessibilityLabel(Text.shell("Valuation basis"))
                    }
                    .buttonStyle(.plain).frame(minWidth: 44, minHeight: 44)
                    .nativePopoverSheet(isPresented: $basisPresented) {
                        if let snapshot { NativeCapitalBasisSheet(snapshot: snapshot) }
                    }
                    .accessibilityIdentifier("native.capital.basis")
                }
                if let date = NativeFinancialDay.display(capital.asOf) {
                    Text(verbatim: "·").accessibilityHidden(true)
                    Text.shell("As of \(date.formatted(.dateTime.day().month()))")
                }
            }
            .font(.footnote).foregroundStyle(.secondary)
        }

        /// A holding without a price needs a price; a priced holding or another position needs a rate.
        @ViewBuilder private func completion(_ capital: NativeOverviewCapital) -> some View {
            if let holding = (capital.assets + capital.liabilities).first(where: { $0.gap == .price })?.holdingID {
                Button {
                    shell.open(
                        .investment(root: .capital, spaceID: ledger.spaceID.rawValue, positionID: holding.rawValue))
                } label: {
                    Text.shell("Add price")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.capital.addPrice").nativeWriteControl()
            } else if (capital.assets + capital.liabilities).contains(where: {
                $0.amount == nil && $0.gap != .notOpened
            })
                || !(capital.assets + capital.liabilities).contains(where: { $0.gap == .notOpened })
            {
                // A holding that opens after the cutoff has no value yet, and no rate can give it one.
                Button {
                    addingRate = true
                } label: {
                    Text.shell("Add rate")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.capital.addRate").nativeWriteControl()
            }
        }

        private func figure(_ key: LocalizedStringKey, _ money: Money?, estimated: Bool) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(key).font(.footnote).foregroundStyle(.secondary)
                OverviewAmount(money: money, estimated: estimated)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// What the net worth rests on: its day and currency, each position without a value, each converted position,
    /// and the rates in use.
    struct NativeCapitalBasisSheet: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var rates = false

        private var positions: [NativeOverviewPosition] { snapshot.capital.assets + snapshot.capital.liabilities }
        private var missing: [NativeOverviewPosition] { positions.filter { $0.amount == nil } }
        private var converted: [NativeOverviewPosition] { positions.filter { $0.amount != nil && $0.isEstimated } }

        var body: some View {
            NavigationStack {
                List {
                    scope
                    missingSection
                    convertedSection
                    ratesSection
                }
                .navigationTitle(Text.shell("Valuation basis")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .sheet(isPresented: $rates) { NativeOverviewCurrencySheet(addRate: false) }
            }
        }

        private var scope: some View {
            Section {
                if let day = NativeFinancialDay.display(snapshot.capital.asOf) {
                    let date = day.formatted(.dateTime.day().month().year().locale(locale))
                    Text.shell("Current valuation · as of \(date) · \(snapshot.query.reportingCurrency.code)")
                        .accessibilityIdentifier("native.capital.basis.scope")
                }
            }
        }
        @ViewBuilder private var missingSection: some View {
            if !missing.isEmpty {
                Section {
                    ForEach(missing, id: \.id) { position in row(position) }
                } header: {
                    Text.shell("Without a value").foregroundStyle(Lumen.secondaryInk)
                } footer: {
                    Text.shell("Add a price or a rate to complete net worth.")
                }
            }
        }
        @ViewBuilder private var convertedSection: some View {
            if !converted.isEmpty {
                Section {
                    ForEach(converted, id: \.id) { position in row(position) }
                } header: {
                    Text.shell("Converted values").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
        private var ratesSection: some View {
            Section {
                if snapshot.query.rates.isEmpty {
                    Text.shell("No rates").accessibilityIdentifier("native.capital.basis.noRates")
                }
                ForEach(snapshot.query.rates, id: \.id) { rate in
                    NativeManualRateSummary(basis: rate)
                        .accessibilityIdentifier("native.capital.basis.rate.\(rate.id.rawValue)")
                }
                Button {
                    rates = true
                } label: {
                    Text.shell("Currency and rates")
                }
            } header: {
                Text.shell("Rates").foregroundStyle(Lumen.secondaryInk)
            }
        }
        private func row(_ position: NativeOverviewPosition) -> some View {
            NativePositionRow(
                name: hidden ? Localizer(locale: locale)("Account") : position.name, amount: position.amount,
                isEstimated: position.isEstimated
            )
            .accessibilityIdentifier("native.capital.basis.position.\(position.id)")
        }
    }
#endif
