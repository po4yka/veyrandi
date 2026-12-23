#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeHoldingLead<PriceAction: View>: View {
        let name: String
        let currency: Currency
        let result: NativeHoldingResult?
        let current: NativeHoldingResult?
        let missing: LocalizedStringKey
        @Binding var part: NativeHoldingPart?
        @ViewBuilder let priceAction: PriceAction
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        private var text: Localizer { .init(locale: locale) }
        private var value: QuantizedMoney? { result?.value?.quantizedMoney }

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                if !hidden {
                    Text(verbatim: name).font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(Color.primary).accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: 4) {
                    caption.font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    figure.id(figureKind).transition(.opacity)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spokenValue))
                .accessibilityIdentifier("native.investment.currentValue")
                if value == nil {
                    Text.shell(missing).font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                    priceAction.padding(.top, 8)
                }
                if !hidden, let total = result?.total?.quantizedMoney {
                    outcome(total).padding(.top, 8)
                } else if !hidden, result?.mixesCurrencies == true {
                    Text.shell("The amounts are in different currencies, so the total gain or loss is unknown.")
                        .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                }
                if let result {
                    let threads = NativeHoldingThreads(result)
                    if hidden || !result.mixesCurrencies && !threads.isEmpty {
                        NativeHoldingResultMark(threads: threads, part: part).padding(.top, 12)
                    }
                }
            }
            .padding(.vertical, 4)
        }

        private var caption: Text {
            guard let date = result?.priceDay.flatMap(NativeFinancialDay.display) else {
                return Text.shell("Value of your share")
            }
            let day = text("As of \(date.formatted(.dateTime.day().month().year().shown(in: locale)))")
            return Text(verbatim: text("Value of your share") + " · " + day)
        }

        private var figureKind: String {
            (value?.money.currency.code ?? "") + (value?.quantization.wasRounded == true ? "≈" : "")
        }

        @ViewBuilder private var figure: some View {
            if hidden || value != nil {
                LumenMoneyText(
                    money: value?.money, currency: currency, size: .hero,
                    estimated: value?.quantization.wasRounded ?? false)
            } else {
                Text(verbatim: "—").font(Font.allo(.largeTitle, weight: .medium)).foregroundStyle(Color.primary)
            }
        }

        private func outcome(_ total: QuantizedMoney) -> some View {
            let colors = OverviewColors(palette: palette)
            let ink =
                total.money.amount.isZero
                ? Color.primary : total.money.amount.isNegative ? colors.negative : colors.positive
            return VStack(alignment: .leading, spacing: 4) {
                Text.shell("Total gain or loss").font(Font.allo(.subheadline))
                    .foregroundStyle(OverviewColors.secondaryLabel).fixedSize(horizontal: false, vertical: true)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { figures(total, ink: ink) }
                    VStack(alignment: .leading, spacing: 4) { figures(total, ink: ink) }
                }
                .id(total.money.amount.isNegative).transition(.opacity)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spokenOutcome))
            .accessibilityIdentifier("native.investment.total")
        }

        @ViewBuilder private func figures(_ total: QuantizedMoney, ink: Color) -> some View {
            LumenMoneyText(
                money: total.money, size: .card, signed: true, estimated: total.quantization.wasRounded, ink: ink)
            if let percent = result?.percent {
                Text(verbatim: NativeHoldingText.percent(percent.value, locale: locale))
                    .font(Font.allo(.body, weight: .medium)).monospacedDigit().foregroundStyle(ink).lineLimit(1)
            }
        }

        private var spokenValue: String {
            let label = text("Value of your share")
            if hidden { return label + ", " + text("Amounts are hidden") }
            return label + ", " + (NativeHoldingText.spoken(current?.value, locale: locale) ?? text("Unavailable"))
        }

        private var spokenOutcome: String {
            [
                text("Total gain or loss"), NativeHoldingText.spoken(current?.total, signed: true, locale: locale),
                current?.percent.map { NativeHoldingText.percent($0.value, locale: locale) },
            ].compactMap(\.self).joined(separator: ", ")
        }
    }

    enum NativeHoldingText {
        static func money(_ value: ExactQuantity?, signed: Bool = false, locale: Locale) -> String? {
            guard let value = value?.quantizedMoney else { return nil }
            return (value.quantization.wasRounded ? "≈\u{00A0}" : "")
                + Localizer(locale: locale).money(value.money, signed: signed)
        }

        static func spoken(_ value: ExactQuantity?, signed: Bool = false, locale: Locale) -> String? {
            guard let value = value?.quantizedMoney else { return nil }
            let text = Localizer(locale: locale)
            let amount = text.money(value.money, signed: signed)
            return value.quantization.wasRounded ? text("About \(amount)") : amount
        }

        static func percent(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(
                .percent.scale(1).locale(locale).precision(.fractionLength(0))
                    .sign(strategy: .always(includingZero: false))
            )
            .replacingOccurrences(of: "\u{00A0}", with: "\u{202F}")
            .replacingOccurrences(of: "-", with: "\u{2212}")
        }
    }
#endif
