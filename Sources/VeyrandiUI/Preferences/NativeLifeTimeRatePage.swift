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
                        if let text = moneyText(rate) {
                            Text(verbatim: text).monospacedDigit().accessibilityIdentifier("native.timeRate.money")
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
            Section {
                if let unit = try? Money(.one, currency: rate.currency), let hours = try? rate.hours(for: unit),
                    let value = try? NativeLifeTimeValue(hours: hours)
                {
                    LabeledContent {
                        Text(verbatim: text.lifeTime(value)).monospacedDigit()
                            .accessibilityLabel(Text(verbatim: text.lifeTimeLong(value)))
                    } label: {
                        Text(verbatim: text.money(unit))
                    }
                    .accessibilityIdentifier("native.timeRate.perUnit")
                }
                if let hour = money(rate, hours: .one) {
                    LabeledContent {
                        Text(verbatim: text.money(hour)).monospacedDigit()
                    } label: {
                        Text.shell("1 hour")
                    }
                    .accessibilityIdentifier("native.timeRate.perHour")
                }
            }
        }

        private func money(_ rate: MoneyTimeRate, hours: ExactRational) -> Money? {
            guard let quantity = try? rate.amount(forHours: hours),
                let scale = try? DecimalQuantization(scale: rate.currency.minorUnits)
            else { return nil }
            return try? MoneyCalculations.quantize(quantity, using: scale).money
        }

        private func timeText(_ rate: MoneyTimeRate) -> String? {
            guard let money = try? LocalizedMoneyInput.parse(amount, currency: rate.currency, locale: locale),
                !money.isNegative,
                let hours = try? rate.hours(for: money), let value = try? NativeLifeTimeValue(hours: hours)
            else { return nil }
            return Localizer(locale: locale).lifeOfYours(value)
        }

        private func moneyText(_ rate: MoneyTimeRate) -> String? {
            guard let entered = try? LocalizedMoneyInput.parse(minutes, currency: rate.currency, locale: locale),
                !entered.isNegative,
                let hours = try? ExactRational(entered.amount).divided(by: ExactRational(ExactDecimal(integer: 60))),
                let money = money(rate, hours: hours)
            else { return nil }
            return Localizer(locale: locale).money(money)
        }
    }
#endif
