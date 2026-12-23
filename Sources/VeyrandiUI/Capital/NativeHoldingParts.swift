#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeHoldingParts: View {
        let result: NativeHoldingResult
        let ownsWhole: Bool
        @Binding var part: NativeHoldingPart?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.layoutDirection) private var direction

        private var parts: [NativeHoldingPart] {
            NativeHoldingPart.allCases.filter {
                switch $0 {
                case .held: result.held != nil
                case .sold: result.sold != nil
                case .income: !result.income.isEmpty
                }
            }
        }

        var body: some View {
            if !parts.isEmpty {
                Section {
                    if result.isHeldOnly {
                        cost
                    } else {
                        ForEach(parts, id: \.self) { item in
                            if hidden {
                                row(item).accessibilityElement(children: .combine).accessibilityIdentifier(id(item))
                            } else {
                                Button {
                                    part = part == item ? nil : item
                                } label: {
                                    row(item).contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(part == item ? .isSelected : [])
                                .accessibilityIdentifier(id(item))
                            }
                        }
                    }
                    if let fees = result.fees {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            if !result.isHeldOnly { NativeHoldingPartSwatch(part: .income, rises: nil).hidden() }
                            plain(
                                "Fees included", NativeHoldingText.money(fees, locale: locale),
                                missing: "Unavailable", id: "native.investment.fees")
                        }
                    }
                }
                .onChange(of: parts) { _, parts in
                    if let part, !parts.contains(part) { self.part = nil }
                }
            }
        }

        private var cost: some View {
            let paid = result.held?.paid
            return plain(
                "Paid",
                ownsWhole
                    ? paid.flatMap { Localizer(locale: locale).capitalAmount($0) }
                    : NativeHoldingText.money(paid, locale: locale),
                missing: "Purchase cost unknown", id: "native.investment." + (ownsWhole ? "currentCost" : "paid"))
        }

        private func plain(
            _ title: LocalizedStringKey, _ value: String?, missing: LocalizedStringKey, id: String
        ) -> some View {
            LabeledContent {
                if hidden {
                    HiddenCapitalValue()
                } else if let value {
                    Text(verbatim: value).monospacedDigit().foregroundStyle(Color.primary)
                } else {
                    Text.shell(missing).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }

        private func row(_ item: NativeHoldingPart) -> some View {
            let gains = gains(item)
            let stacked = textSize.isAccessibilitySize
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return HStack(alignment: .firstTextBaseline, spacing: 8) {
                NativeHoldingPartSwatch(part: item, rises: rises(gains))
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 6 }
                layout {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell(title(item)).font(Font.allo(.body, weight: part == item ? .medium : .regular))
                            .foregroundStyle(Color.primary)
                        if !hidden { flow(item) }
                    }
                    if !stacked { Spacer(minLength: 8) }
                    VStack(alignment: stacked ? .leading : .trailing, spacing: 4) {
                        if hidden {
                            HiddenCapitalValue()
                        } else if gains.isEmpty {
                            Text.shell("Unavailable").foregroundStyle(Color.primary)
                        } else {
                            ForEach(gains, id: \.unit) { gain in
                                Text(verbatim: NativeHoldingText.money(gain, signed: true, locale: locale) ?? "")
                                    .monospacedDigit().foregroundStyle(ink(rises([gain])))
                                    .fittedFigure()
                                    .accessibilityLabel(
                                        Text(
                                            verbatim: NativeHoldingText.spoken(gain, signed: true, locale: locale)
                                                ?? ""))
                            }
                        }
                    }
                    .layoutPriority(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        @ViewBuilder private func flow(_ item: NativeHoldingPart) -> some View {
            let source = item == .held ? result.held : item == .sold ? result.sold : nil
            let paid = NativeHoldingText.money(source?.paid, locale: locale)
            let value = NativeHoldingText.money(source?.value, locale: locale)
            if paid != nil || value != nil {
                let text = Localizer(locale: locale)
                let arrow = direction == .rightToLeft ? " ← " : " → "
                let after = { (amount: String) in item == .sold ? text("Received \(amount)") : text("Now \(amount)") }
                let spoken = [
                    NativeHoldingText.spoken(source?.paid, locale: locale).map { text("Paid \($0)") },
                    NativeHoldingText.spoken(source?.value, locale: locale).map(after),
                ].compactMap(\.self).joined(separator: ", ")
                Text(
                    verbatim: paid == nil
                        ? value.map(after) ?? "" : [paid, value].compactMap(\.self).joined(separator: arrow)
                )
                .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityLabel(Text(verbatim: spoken))
            }
        }

        private func gains(_ item: NativeHoldingPart) -> [ExactQuantity] {
            switch item {
            case .held: [result.held?.gain].compactMap(\.self)
            case .sold: [result.sold?.gain].compactMap(\.self)
            case .income: result.income
            }
        }

        private func rises(_ gains: [ExactQuantity]) -> Bool? {
            guard !hidden, let gain = gains.first?.quantizedMoney?.money.amount, !gain.isZero else { return nil }
            return !gain.isNegative
        }

        private func ink(_ rises: Bool?) -> Color {
            let colors = OverviewColors(palette: palette)
            return rises.map { $0 ? colors.positive : colors.negative } ?? .primary
        }

        private func title(_ item: NativeHoldingPart) -> LocalizedStringKey {
            switch item {
            case .held: "Unrealized gain"
            case .sold: "Realized gain"
            case .income: "Income"
            }
        }

        private func id(_ item: NativeHoldingPart) -> String {
            switch item {
            case .held: "native.investment.gain"
            case .sold: "native.investment.realized"
            case .income: "native.investment.income"
            }
        }
    }
#endif
