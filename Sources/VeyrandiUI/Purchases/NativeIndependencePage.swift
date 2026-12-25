#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeIndependencePage: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height
        @Environment(\.nativePalette) private var palette
        @State private var draft: NativeIndependenceDraft?
        @State private var cost = ""
        @State private var yearly = false
        @State private var saveFailed = false
        @State private var fitsPlot = true
        @FocusState private var focus: String?

        private var stored: NativeIndependenceInputs? { session.book.settings.independence }

        private var currency: Currency? {
            stored?.currency ?? currencySession?.value?.reportingCurrency
                ?? ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
        }

        private var fields: Binding<NativeIndependenceDraft> {
            Binding(
                get: { draft ?? NativeIndependenceDraft(stored, locale: locale) },
                set: {
                    draft = $0
                    saveFailed = false
                })
        }

        private var inputs: NativeIndependenceInputs? { fields.wrappedValue.inputs(currency: currency, locale: locale) }

        private var savable: Bool { inputs != nil && inputs != stored }

        private var available: Bool {
            guard let scenario = inputs?.scenario, case .success = IndependenceEngine.scenario(scenario) else {
                return false
            }
            return true
        }

        private var pinned: Bool { !textSize.isAccessibilitySize && height != .compact }

        var body: some View {
            if hidden {
                LumenForm {
                    Section {
                        Text.shell("Amounts are hidden").accessibilityIdentifier("native.independence.hidden")
                        NativeShowAmountsButton(identifier: "native.independence.showAmounts")
                    }
                }
                .independencePage()
            } else {
                form.independencePage()
                    .lumenRevealsFocus(focus)
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if pinned { pinnedLead }
                    }
                    .safeAreaInset(edge: .bottom) {
                        VStack(spacing: 0) {
                            if savable {
                                VStack(alignment: .leading, spacing: 0) {
                                    if saveFailed {
                                        problem("The scenario could not be saved. Try again.").padding([
                                            .horizontal, .top,
                                        ])
                                    }
                                    saveAction
                                }
                                .transition(.opacity)
                            }
                        }
                        .animation(Motion.fade, value: savable)
                    }
                    .onGeometryChange(for: Bool.self) {
                        $0.size.height >= 420
                    } action: {
                        fitsPlot = $0
                    }
            }
        }

        private var pinnedLead: some View {
            lead.padding(.vertical, 8)
                .background {
                    Lumen.page.ignoresSafeArea(edges: .top)
                        .overlay(alignment: .bottom) {
                            Lumen.page.frame(height: 12)
                                .mask { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom) }
                                .offset(y: 12)
                                .allowsHitTesting(false)
                        }
                        .id(fitsPlot)
                }
                .animation(nil, value: fitsPlot)
        }

        private var saveAction: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell("Save")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(session.isSaving)
            .accessibilityIdentifier("native.independence.save")
            .padding()
        }

        private var form: some View {
            LumenForm {
                if textSize.isAccessibilitySize {
                    Section { lead }
                } else if !pinned {
                    lead.listRowInsets(.init()).lumenOpenRows()
                }
                Section {
                    NativeIndependenceField(
                        title: "Yearly spending", unit: currency?.code, id: "spending", text: fields.spending,
                        focus: $focus)
                    NativeIndependenceField(
                        title: "Yearly saving", unit: currency?.code, id: "saving", text: fields.saving, focus: $focus)
                    NativeIndependenceField(
                        title: "Current savings", unit: currency?.code, id: "savings", text: fields.savings,
                        focus: $focus)
                } footer: {
                    amountsFooter
                }
                rates
                if available { trial }
            }
        }

        @ViewBuilder private var rates: some View {
            Section {
                NativeIndependenceField(
                    title: "Withdrawal rate", unit: "%", id: "withdrawal", text: fields.withdrawal, focus: $focus)
                ForEach(NativePublishedWithdrawalRate.all) { rate in
                    NativePublishedWithdrawalRateRow(rate: rate, text: fields.withdrawal)
                }
            } footer: {
                if NativeIndependenceDraft.rejectsPercent(fields.wrappedValue.withdrawal, locale) {
                    problem("Enter a valid percent.")
                }
            }
            Section {
                NativeIndependenceField(
                    title: "Real yearly return", note: "After inflation", unit: "%", id: "return",
                    text: fields.real, focus: $focus)
            } footer: {
                if NativeIndependenceDraft.rejectsPercent(fields.wrappedValue.real, locale) {
                    problem("Enter a valid percent.")
                }
            }
        }

        private var trial: some View {
            Section {
                NativeIndependenceField(title: "Cost", unit: currency?.code, id: "cost", text: $cost, focus: $focus)
                Toggle(isOn: $yearly) { Text.shell("Every year") }
                    .accessibilityIdentifier("native.independence.yearly")
            } header: {
                Text.shell("Try a cost")
            } footer: {
                if currency != nil, NativeIndependenceDraft.rejectsAmount(cost, currency, locale) {
                    problem("Enter a valid amount.")
                }
            }
        }

        private var lead: some View {
            let inputs = inputs
            let money = NativeIndependenceDraft.money(cost, currency, locale)
            let available = available
            return NativeIndependenceLead(
                preview: NativeIndependencePreview(
                    target: fields.wrappedValue.target(currency: currency, locale: locale), inputs: inputs?.scenario,
                    cost: available
                        ? money.map {
                            let amount = $0.amount.doubleApproximation
                            return yearly ? .yearly(amount) : .once(amount)
                        } : nil),
                delay: available ? money.flatMap { inputs?.delay(of: $0, yearly: yearly) } : nil,
                missing: fields.wrappedValue.missing(currency: currency, locale: locale), currency: currency,
                drawsPlot: fitsPlot || !pinned)
        }

        @ViewBuilder private var amountsFooter: some View {
            if currency == nil {
                problem("Set a reporting currency in Settings.")
            } else if fields.wrappedValue.hasInvalidAmount(currency: currency, locale: locale) {
                problem("Enter a valid amount.")
            } else {
                Text.shell("A scenario from your inputs, not a forecast.")
            }
        }

        private func problem(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).accessibilityIdentifier("native.independence.invalid")
        }

        private func save() async {
            guard let inputs else { return }
            let saved = fields.wrappedValue
            if await session.update({ $0.settings.independence = inputs }) {
                if draft == saved { draft = nil }
            } else {
                saveFailed = true
            }
        }
    }

    extension View {
        fileprivate func independencePage() -> some View {
            accessibilityIdentifier("native.independence")
                .navigationTitle(Text.shell("Financial independence")).toolbarTitleDisplayMode(.inline)
                .settingsSheetClose()
        }
    }

    @MainActor extension NativeIndependenceText {
        static func assumptions(_ inputs: NativeIndependenceInputs, locale: Locale) -> String {
            let rate = percent(inputs.withdrawalPercent, locale: locale)
            let real = percent(inputs.realReturnPercent, locale: locale)
            return Localizer(locale: locale)("independence.rates \(rate) \(real)")
        }

        static func line(_ line: NativeCheckLine<NativeIndependenceDelay>, locale: Locale) -> Text {
            switch line {
            case .value(let value):
                let years = value.delay.years
                guard years > 0 else { return Text.shell("No delay") }
                return Text.shell("\(Localizer(locale: locale).scenarioYears(years)) later")
            case .unavailable(let reason): return gap(reason)
            }
        }

        static func gap(_ gap: NativeCheckGap) -> Text {
            switch gap {
            case .independence(.noSaving): Text.shell("Not available: No yearly saving after this cost")
            case .independence(.noWithdrawalRate): Text.shell("Not available: No withdrawal rate")
            case .independence(.returnAtOrBelowTotalLoss):
                Text.shell("Not available: The real return loses all savings")
            case .independence(.unreachable): Text.shell("Not available: Savings never reach the target")
            case .independence: Text.shell("Not available: Check the scenario inputs")
            default: Text.shell("Not available: Set a scenario in Personal facts")
            }
        }
    }

    extension Localizer {
        func scenarioYears(_ years: Double) -> String {
            guard years > 0 else { return self("Reached") }
            let days = years * 365.25
            guard days >= 1 else { return self("Less than a day") }
            guard days >= 365 else { return self("\(Int(days.rounded(.up))) days") }
            let shown = years.formatted(.number.locale(locale).precision(.fractionLength(1)))
            return self("independence.years \(shown)")
        }
    }
#endif
