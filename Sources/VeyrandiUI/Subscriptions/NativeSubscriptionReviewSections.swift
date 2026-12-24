#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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

        func sentence(_ value: String.LocalizationValue) -> Text {
            Text(verbatim: Localizer(locale: locale)(value))
        }

        func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month().year()) ?? ""
        }
    }

    struct NativeSubscriptionDecisionSection: View {
        let points: [SubscriptionDecisionPoint]
        let accounts: [Account]
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            Section {
                if points.isEmpty { Text.shell("Nothing to decide in the next 60 days.") }
                ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: point.name).font(Font.allo(.body, weight: .medium))
                        sentence(point).font(Font.allo(.subheadline))
                        Text.shell("Decide by \(text.day(point.decideBy))").font(Font.allo(.footnote)).foregroundStyle(
                            Lumen.secondaryInk)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text.shell("Decide in the next 60 days")
            }
        }

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden, figures: figures) }

        private func sentence(_ point: SubscriptionDecisionPoint) -> Text {
            switch point.kind {
            case .trialEnds: return Text.shell("The free trial ends and paid charges start.")
            case .termEnds: return Text.shell("The prepaid or fixed term ends.")
            case .accountExpires(let id):
                let name = accounts.first { $0.id == id }?.name ?? ""
                return Text.shell("The paying account \(name) expires.")
            case .priceChange(let old, let new, let from):
                if hidden { return text.sentence("The price changes on \(text.day(from)).") }
                let percent =
                    point.percentChange.map { value in
                        value.formatted(.percent.scale(1).locale(text.locale).sign(strategy: .always()))
                            .replacingOccurrences(of: "\u{00A0}", with: "\u{202F}")
                    } ?? ""
                let (before, after, day) = (text.money(old), text.money(new), text.day(from))
                return Text.shell("The price changes from \(before) to \(after) (\(percent)) on \(day).")
            case .largeRenewal(let charge, let day):
                if hidden || charge == nil { return text.sentence("The plan renews on \(text.day(day)).") }
                let cost = text.cost(charge, on: today)
                return text.sentence("The plan renews for \(cost) on \(text.day(day)).")
            }
        }
    }

    struct NativeSubscriptionChargeCheckSection: View {
        let checks: [SubscriptionChargeCheck]
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            if !checks.isEmpty {
                Section {
                    ForEach(Array(checks.enumerated()), id: \.offset) { _, check in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: check.name).font(Font.allo(.body, weight: .medium))
                            Text.shell("Expected on \(text.day(check.slot))")
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            result(check.result).font(Font.allo(.subheadline))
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
