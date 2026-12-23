#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeTimeRatePage: View {
        @Environment(\.nativeLifeTime) private var lifeTime
        @Figures private var figures
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @State private var amount = ""
        @State private var minutes = ""
        @State private var costs: [NativeTimedCost]?
        @State private var chosen: NativeTimedCost.ID?
        @State private var drawn: WorkSpool?
        @State private var loaded = false
        @State private var covered = false
        @State private var setting = false
        @FocusState private var focus: NativeTimeExchangeFields.Field?

        private var day: FinancialDate? { ledger?.financialDay(referenceDate) }
        private var rate: MoneyTimeRate? { day.flatMap { lifeTime?.rate(on: $0) } }

        private var typed: Bool { !amount.isEmpty || !minutes.isEmpty }
        private var cost: NativeTimedCost? { costs?.first { $0.id == chosen } ?? costs?.first }

        private var exchange: NativeTimeExchange? {
            guard !hidden, let rate, costs != nil else { return nil }
            if !amount.isEmpty {
                guard let money = NativeTimeExchange.money(amount, currency: rate.currency, locale: locale),
                    let hours = NativeTimeExchange.hours(of: money, at: rate)
                else { return nil }
                return NativeTimeExchange(money: money, hours: hours, life: figures.life(money, at: rate))
            }
            if !minutes.isEmpty {
                guard let hours = NativeTimeExchange.hours(forMinutes: minutes, locale: locale),
                    let money = NativeTimeExchange.money(forMinutes: minutes, at: rate, locale: locale)
                else { return nil }
                return NativeTimeExchange(money: money, hours: hours, life: figures.life(hours: hours))
            }
            if let cost {
                return NativeTimeExchange(
                    title: cost.title, money: cost.money, hours: cost.hours, life: cost.time.ofYourLife)
            }
            return rate.shownMoney(forHours: .one).map {
                NativeTimeExchange(money: $0, hours: .one, life: figures.life(hours: .one))
            }
        }

        private var spool: WorkSpool? {
            guard rate != nil else { return nil }
            return WorkSpool(hours: exchange.flatMap { OverviewChartGeometry.number($0.hours) } ?? 0)
        }

        var body: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    Section { lead.lumenRowID("native.timeRate.lead").lumenOpenRows() }
                    if hidden {
                        if purchases != nil { Section { rateRow(nil) } }
                    } else if let rate {
                        Section {
                            NativeTimeExchangeFields(
                                amount: $amount, minutes: $minutes, focus: $focus, exchange: exchange
                            )
                            .lumenRowID("native.timeRate.fields")
                            rateRow(rate)
                        }
                        if let costs, !costs.isEmpty {
                            Section {
                                ForEach(costs) { row in
                                    NativeTimedCostRow(cost: row, selected: !typed && row.id == cost?.id) {
                                        select(row.id)
                                        withAnimation(reduceMotion ? nil : Motion.settle()) {
                                            proxy.scrollTo("native.timeRate.lead")
                                        }
                                    }
                                }
                            } header: {
                                Text.shell("Costs")
                            }
                        }
                        unitSection(rate)
                    }
                }
                .onChange(of: exchange?.life) { if focus != nil { proxy.scrollTo("native.timeRate.fields") } }
            }
            .contentMargins(.top, 0, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("native.timeRate")
            .navigationTitle(Text.shell("Money and time")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
            .navigationDestination(isPresented: $setting) {
                if let purchases { NativeRateSetting(session: purchases) }
            }
            .onChange(of: figures, initial: true) { load() }
            .onChange(of: ledger?.financialRead?.basis) { load() }
            .onChange(of: spool) { wind() }
            .onChange(of: covered) { wind() }
            .onChange(of: amount) { if !amount.isEmpty { minutes = "" } }
            .onChange(of: minutes) { if !minutes.isEmpty { amount = "" } }
            .onDisappear { covered = true }
            .task {
                guard covered else { return }
                if !reduceMotion {
                    do { try await Task.sleep(for: Motion.medium) } catch { return }
                }
                covered = false
            }
        }

        private func select(_ id: NativeTimedCost.ID) {
            focus = nil
            amount = ""
            minutes = ""
            chosen = id
        }

        private func load() {
            costs =
                rate == nil || hidden ? nil : day.map { NativeTimedCost.latest(in: ledger, asOf: $0, figures: figures) }
            guard !loaded, !hidden else { return }
            drawn = spool
            loaded = true
        }

        private func wind() {
            guard !hidden, !covered else { return }
            withAnimation(Motion.settle(reduceMotion ? Motion.reduced : Motion.lumenDuration)) { drawn = spool }
        }

        private var lead: some View {
            VStack(spacing: 16) {
                WorkSpoolMark(face: hidden ? .hidden : rate == nil ? .unset : .time(drawn ?? WorkSpool(hours: 0)))
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } else if rate == nil {
                    NativeRateOffer(open: purchases == nil ? nil : { setting = true })
                } else if let exchange {
                    NativeTimeExchangeReadout(exchange: exchange)
                } else if typed {
                    Text.shell("Enter a valid amount.").foregroundStyle(Lumen.secondaryInk)
                }
            }
            .frame(maxWidth: .infinity)
        }

        @ViewBuilder private func rateRow(_ rate: MoneyTimeRate?) -> some View {
            let hour = rate?.shownMoney(forHours: .one)
            let row = LabeledContent {
                if let hour { Text(verbatim: Localizer(locale: locale).money(hour)).monospacedDigit() }
            } label: {
                label(rate == nil ? nil : WorkSpoolGlyph(part: 1), Text.shell("Hourly rate"))
            }
            if let purchases {
                NavigationLink {
                    NativeRateSetting(session: purchases)
                } label: {
                    row
                }
                .accessibilityIdentifier("native.timeRate.perHour")
            } else {
                row.accessibilityIdentifier("native.timeRate.perHour")
            }
        }

        private func unitSection(_ rate: MoneyTimeRate) -> some View {
            let text = Localizer(locale: locale)
            let days = spool?.daysPerMark ?? 1
            return Section {
                if let money = rate.shownMoney(forHours: ExactRational(ExactDecimal(integer: Int64(days * 8)))) {
                    LabeledContent {
                        Text(verbatim: text.money(money)).monospacedDigit()
                    } label: {
                        label(WorkSpoolGlyph(part: 1, day: true), Text(verbatim: text("\(days) work days")))
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.timeRate.perDay")
                }
                if let minutes = NativeTimeExchange.minutesPerUnit(rate, locale: locale) {
                    LabeledContent {
                        Text(verbatim: minutes).monospacedDigit()
                    } label: {
                        label(
                            WorkSpoolGlyph(part: 1 / max(OverviewChartGeometry.number(rate.perHour) ?? 1, 1e-6)),
                            Text(verbatim: text("Minutes for \(text.money(Money(.one, currency: rate.currency)))")))
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.timeRate.perUnit")
                }
            }
        }

        private func label(_ glyph: WorkSpoolGlyph?, _ title: Text) -> some View {
            HStack(spacing: 12) {
                glyph
                title
            }
        }
    }

    private struct NativeTimeExchangeReadout: View {
        let exchange: NativeTimeExchange
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            VStack(spacing: 4) {
                if let title = exchange.title {
                    Text(verbatim: title).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                }
                LumenMoneyText(money: exchange.money, size: .row)
                if let life = exchange.life {
                    Text(verbatim: life).font(Lumen.figureFont(22, weight: .semibold, relativeTo: .title2))
                        .contentTransition(reduceMotion ? .identity : .numericText())
                        .animation(reduceMotion ? nil : Motion.settle(), value: life)
                }
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.timeRate.time")
        }
    }

    private struct NativeRateOffer: View {
        let open: (() -> Void)?
        @Environment(\.nativePalette) private var palette

        var body: some View {
            Text.shell(
                "Costs can show as the work time you gave for them. Enter what you earn in one hour after tax."
            )
            .multilineTextAlignment(.center).foregroundStyle(Lumen.secondaryInk)
            if let open {
                Button(action: open) {
                    Text.shell("Set an hourly rate").font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                }
                .lumenPrimaryAction().controlSize(.large)
                .accessibilityIdentifier("native.timeRate.basis")
            }
        }
    }

    private struct NativeRateSetting: View {
        let session: NativePurchaseSession
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            NativeEarningBasisPage(session: session) { dismiss() }
        }
    }
#endif
