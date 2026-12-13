#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLifeTimeRatePage: View {
        @Environment(\.nativeLifeTime) private var lifeTime
        @Figures private var figures
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @State private var amount = ""
        @State private var minutes = ""

        private var rate: MoneyTimeRate? {
            ledger?.financialDay(referenceDate).flatMap { lifeTime?.rate(on: $0) }
        }

        var body: some View {
            LumenForm {
                if hidden {
                    Section { Text.shell("Amounts are hidden") }
                } else if let rate {
                    rateSection(rate)
                    Section {
                        TextField(text: $amount) { Text.shell("Amount") }
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("native.timeRate.amount")
                        if let text = timeText(rate) {
                            Text(verbatim: text).monospacedDigit().accessibilityIdentifier("native.timeRate.time")
                        }
                    }
                    Section {
                        TextField(text: $minutes) { Text.shell("Minutes") }
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("native.timeRate.minutes")
                        if let money = Self.money(forMinutes: minutes, at: rate, locale: locale) {
                            Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
                                .accessibilityIdentifier("native.timeRate.money")
                        }
                    }
                } else {
                    Section {
                        if let purchases {
                            NavigationLink {
                                NativeEarningBasisPage(session: purchases)
                            } label: {
                                Text.shell("Earning basis")
                            }
                            .accessibilityIdentifier("native.timeRate.basis")
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.timeRate")
            .navigationTitle(Text.shell("Money and time")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }

        @ViewBuilder private func rateSection(_ rate: MoneyTimeRate) -> some View {
            let text = Localizer(locale: locale)
            let unit = Money(.one, currency: rate.currency)
            Section {
                if let minutes = Self.minutesPerUnit(rate, locale: locale) {
                    LabeledContent {
                        Text(verbatim: minutes).monospacedDigit()
                    } label: {
                        Text(verbatim: text("Minutes for \(text.money(unit))"))
                    }
                    .accessibilityIdentifier("native.timeRate.perUnit")
                }
                if let hour = rate.shownMoney(forHours: .one) {
                    LabeledContent {
                        Text(verbatim: text.money(hour)).monospacedDigit()
                    } label: {
                        Text.shell("1 hour")
                    }
                    .accessibilityIdentifier("native.timeRate.perHour")
                }
            }
        }

        static func minutesPerUnit(_ rate: MoneyTimeRate, locale: Locale) -> String? {
            let minutes: ExactRational
            do { minutes = try rate.minutesForOneUnit() } catch { return nil }
            let fraction = minutes.canonicalNumerator + "/" + minutes.canonicalDenominator
            do {
                let rounded = try minutes.quantized(using: .init(scale: 6)).value
                guard rounded.isPositive else { return fraction }
                return rounded.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...6)))
            } catch { return fraction }
        }

        private func entered(_ text: String, _ currency: Currency) -> Money? {
            do {
                let money = try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
                return money.isNegative ? nil : money
            } catch { return nil }
        }

        private func timeText(_ rate: MoneyTimeRate) -> String? {
            guard let money = entered(amount, rate.currency), let value = rate.shownTime(for: money) else { return nil }
            return figures.life(hours: value.hours)
        }

        static func money(forMinutes text: String, at rate: MoneyTimeRate, locale: Locale) -> Money? {
            do {
                let minutes = try NativeLocalizedDecimalInput.parse(
                    text, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                return minutes.isNegative ? nil : rate.shownMoney(forMinutes: minutes)
            } catch { return nil }
        }
    }
#endif
