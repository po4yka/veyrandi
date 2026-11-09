#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCurrencySettings: View {
        let onEdit: (NativeManualRateEditorSelection) -> Void
        @Environment(\.nativeCurrencySession) private var session
        @State private var converting = false
        var body: some View {
            if let session {
                Section {
                    if let value = session.value {
                        reportingPicker(session, value: value)
                        ForEach(value.activeRates.filter(\.provenance.manualOverride), id: \.id) { basis in
                            Button {
                                onEdit(.init(previous: basis))
                            } label: {
                                NativeManualRateSummary(basis: basis)
                            }
                            .accessibilityIdentifier("native.settings.manualRate.active.\(basis.id.rawValue)")
                        }
                        Button {
                            onEdit(.init(previous: nil))
                        } label: {
                            Text.shell("Add a manual rate")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.settings.addManualRate")
                        .disabled(session.isSaving || session.isLoading)
                        Button {
                            converting = true
                        } label: {
                            Text.shell("Currency converter")
                        }
                        .accessibilityIdentifier("native.settings.converter")
                        .sheet(isPresented: $converting) {
                            NativeConverterSheet(target: value.reportingCurrency)
                        }
                        links(value)
                    }
                    if session.isLoading || session.isSaving { ProgressView() }
                    if session.failed { failure(session) }
                } header: {
                    Text.shell("Currency and rates").foregroundStyle(Color.primary)
                } footer: {
                    Text.shell(
                        "Reports use this currency. Records keep their original currency and amount."
                    )
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
                }
            }
        }

        @ViewBuilder
        private func links(_ value: NativeCurrencyPreferences) -> some View {
            NavigationLink {
                NativeRateFeedPage()
            } label: {
                LabeledContent {
                    Text.shell(value.feed.map { LocalizedStringKey($0.provenance) } ?? "Off")
                } label: {
                    Text.shell("Rate feed")
                }
            }
            .accessibilityIdentifier("native.settings.rateFeed")
            if !value.facts.isEmpty {
                NavigationLink {
                    NativeManualRateHistory(value: value)
                } label: {
                    Text.shell("Rate history")
                }
            }
        }

        @ViewBuilder
        private func failure(_ session: NativeCurrencySession) -> some View {
            Text.shell(
                session.hasLoaded
                    ? "Currency settings could not be saved. Try again."
                    : "Currency settings could not be opened."
            )
            .accessibilityIdentifier("native.settings.currencyFailure")
            Button {
                Task { await session.load() }
            } label: {
                Text.shell("Retry")
            }
            .buttonStyle(.actionCapsule)
            .disabled(session.isSaving || session.isLoading)
        }

        private func reportingPicker(_ session: NativeCurrencySession, value: NativeCurrencyPreferences) -> some View {
            Picker(
                selection: Binding<String?>(
                    get: { session.value?.reportingCurrency?.code },
                    set: { code in
                        guard let code, let currency = try? Currency(code: code) else { return }
                        Task { await session.chooseReportingCurrency(currency) }
                    })
            ) {
                Text.shell("Not selected").tag(Optional<String>.none)
                NativeCurrencyOptions(identifier: "native.settings.reportingCurrency")
            } label: {
                Text.shell("Reporting currency")
            }
            .pickerStyle(.menu)
            .disabled(session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.reportingCurrency")
            .accessibilityValue(value.reportingCurrency.map { Text(verbatim: $0.code) } ?? Text.shell("Not selected"))
        }
    }

    struct NativeManualRateEditorSelection: Identifiable {
        let id = UUID()
        let previous: ExchangeRateBasis?
        /// The rate that a check lacks: the editor starts with its first pair and its day.
        var missing: NativeMissingRate?

        var source: String? { (previous?.pair.source ?? missing?.sources.first)?.code }
        var destination: String? { (previous?.pair.destination ?? missing?.target)?.code }
        var day: FinancialDate? { previous?.provenance.date ?? missing?.asOf }
    }

    struct NativeCurrencyOptions: View {
        let identifier: String
        private let common = ["EUR", "GEL", "RUB", "USD"]

        var body: some View {
            Section {
                rows(common)
            } header: {
                Text.shell("Common currencies")
            }
            Section {
                rows(Currency.supportedCodes.filter { !common.contains($0) })
            } header: {
                Text.shell("All currencies")
            }
        }

        private func rows(_ codes: [String]) -> some View {
            ForEach(codes, id: \.self) { code in
                Text(verbatim: code).tag(Optional(code))
                    .accessibilityIdentifier("\(identifier).\(code)")
            }
        }
    }

    struct NativeManualRateSummary: View {
        let basis: ExchangeRateBasis
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(
                        verbatim:
                            "1 \(basis.pair.source.code) = \(rateText) \(basis.pair.destination.code)"
                    )
                    .monospacedDigit()
                }
                HStack {
                    Text.shell("Manual")
                    if let day = NativeFinancialDay.display(basis.provenance.date) {
                        Text(day, format: .dateTime.year().month().day())
                    }
                }
                .font(.caption).foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
            .accessibilityElement(children: .combine)
        }

        private var rateText: String {
            basis.rate.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
    }

    private struct NativeManualRateHistory: View {
        let value: NativeCurrencyPreferences
        var body: some View {
            List {
                ForEach(value.facts, id: \.basis.id) { fact in
                    VStack(alignment: .leading, spacing: 6) {
                        NativeManualRateSummary(basis: fact.basis)
                        Text.shell(value.activeRates.contains(fact.basis) ? "Active" : "Replaced")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(Text.shell("Rate history"))
        }
    }
#endif
