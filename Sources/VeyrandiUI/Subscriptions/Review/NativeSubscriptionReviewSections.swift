#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionNames {
        let numbers: NativePlanNumbers
        let hidden: Bool
        let locale: Locale

        func name(_ id: EntityID<Subscription>, _ name: String) -> String {
            hidden ? numbers.subscription(id, locale: locale) : name
        }

        func mark(_ id: EntityID<Subscription>, _ name: String) -> String {
            guard hidden else { return String(name.prefix(1)).uppercased(with: locale) }
            return numbers.subscriptions[id].map { $0.formatted(.number.locale(locale)) } ?? ""
        }

        func ordered<Item>(_ items: [Item], by id: KeyPath<Item, EntityID<Subscription>>) -> [Item] {
            guard hidden else { return items }
            return items.sorted {
                numbers.subscriptions[$0[keyPath: id], default: 0] < numbers.subscriptions[$1[keyPath: id], default: 0]
            }
        }
    }

    struct NativeSubscriptionReviewText {
        let locale: Locale
        let hidden: Bool
        var figures: FigureRenderer?

        func cost(_ value: Money?, on day: FinancialDate?) -> String {
            guard let value, !hidden else { return "" }
            return figures?.text(value, on: day, as: .cost, estimated: false)?.shown ?? money(value)
        }

        func money(_ value: Money?) -> String {
            guard let value, !hidden else { return "" }
            return Localizer(locale: locale).money(value)
        }

        func day(_ value: FinancialDate) -> String {
            let text = NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month().year())
            guard let text, let gap = text.range(of: " ") else { return text ?? "" }
            return text.replacingCharacters(in: gap, with: "\u{00A0}")
        }

        func shortDay(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month(.abbreviated)) ?? ""
        }

        func days(_ values: [FinancialDate]) -> String {
            values.map(shortDay).formatted(.list(type: .and).locale(locale))
        }

        func sentence(_ value: String.LocalizationValue) -> Text {
            Text(verbatim: Localizer(locale: locale)(value))
        }

        func sentence(_ point: SubscriptionDecisionPoint, accounts: [Account], today: FinancialDate) -> Text {
            switch point.kind {
            case .trialEnds: return sentence("The free trial ends and paid charges start.")
            case .termEnds: return sentence("The prepaid or fixed term ends.")
            case .accountExpires(let id):
                let name = accounts.first { $0.id == id }?.name ?? ""
                return sentence("The paying account \(name) expires.")
            case .priceChange(let old, let new, let from):
                if hidden { return sentence("The price changes on \(day(from)).") }
                let percent =
                    point.percentChange.map { value in
                        value.formatted(.percent.scale(1).locale(locale).sign(strategy: .always()))
                            .replacingOccurrences(of: "\u{00A0}", with: "\u{202F}")
                    } ?? ""
                let (before, after, start) = (money(old), money(new), day(from))
                return sentence("The price changes from \(before) to \(after) (\(percent)) on \(start).")
            case .largeRenewal(let charge, let slot):
                if hidden || charge == nil { return sentence("The plan renews on \(day(slot)).") }
                let price = cost(charge, on: today)
                return sentence("The plan renews for \(price) on \(day(slot)).")
            }
        }
    }

    struct NativeSubscriptionChargeCheckSection: View {
        let checks: [SubscriptionChargeCheck]
        let names: NativeSubscriptionNames
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            if !checks.isEmpty {
                Section {
                    ForEach(Array(checks.enumerated()), id: \.offset) { _, check in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Image(systemName: symbol(check.result)).foregroundStyle(Lumen.secondaryInk)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: names.name(check.subscription, check.name))
                                    .font(Font.allo(.body, weight: .medium))
                                result(check.result).font(Font.allo(.subheadline))
                                Text.shell("Expected on \(text.day(check.slot))")
                                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text.shell("This month's charges")
                } footer: {
                    Text.shell(
                        "Records within 3 days of a charge are compared. Nothing is linked or marked as paid."
                    )
                }
            }
        }

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden, figures: figures) }

        private func symbol(_ value: SubscriptionChargeCheckResult) -> String {
            switch value {
            case .matched: "checkmark.circle"
            case .amountDiffers: "exclamationmark.circle"
            case .multiple: "questionmark.circle"
            case .waiting: "clock"
            case .notFound: "minus.circle"
            }
        }

        private func result(_ value: SubscriptionChargeCheckResult) -> Text {
            switch value {
            case .matched(let found): return Text.shell("A record on \(text.day(found.date)) matches.")
            case .amountDiffers(let found, let difference):
                if hidden { return Text.shell("A record on \(text.day(found.date)) has another amount.") }
                let size = difference.isNegative ? difference.negated() : difference
                let (day, cost) = (text.day(found.date), text.cost(size, on: found.date))
                return difference.isNegative
                    ? Text.shell("A record on \(day) is \(cost) less than planned.")
                    : Text.shell("A record on \(day) is \(cost) more than planned.")
            case .multiple(let found):
                let days = found.map { text.day($0.date) }.formatted(.list(type: .and).locale(locale))
                return text.sentence("\(found.count) records could match: \(days).")
            case .waiting: return Text.shell("Waiting for the charge.")
            case .notFound: return Text.shell("No matching record.")
            }
        }
    }
#endif
