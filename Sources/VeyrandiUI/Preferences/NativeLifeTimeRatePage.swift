#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLifeTimeRatePage: View {
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var amount = ""
        @State private var minutes = ""

        private var rate: MoneyTimeRate? {
            NativeFinancialDay.current(referenceDate).flatMap { lifeTime?.rate(on: $0) }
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
                if let value = rate.shownTime(for: unit) {
                    LabeledContent {
                        Text(verbatim: text.lifeTime(value)).monospacedDigit()
                            .accessibilityLabel(Text(verbatim: text.lifeTimeLong(value)))
                    } label: {
                        Text(verbatim: text.money(unit))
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

        private func entered(_ text: String, _ currency: Currency) -> Money? {
            do {
                let money = try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
                return money.isNegative ? nil : money
            } catch { return nil }
        }

        private func timeText(_ rate: MoneyTimeRate) -> String? {
            guard let money = entered(amount, rate.currency), let value = rate.shownTime(for: money) else { return nil }
            return Localizer(locale: locale).lifeOfYours(value)
        }

        static func money(forMinutes text: String, at rate: MoneyTimeRate, locale: Locale) -> Money? {
            guard
                let minutes = try? NativeLocalizedDecimalInput.parse(
                    text, maximumFractionDigits: 128, localeIdentifier: locale.identifier), !minutes.isNegative
            else { return nil }
            return rate.shownMoney(forMinutes: minutes)
        }
    }
#endif
