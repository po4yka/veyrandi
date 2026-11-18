#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Money and dates of the review page. Hidden mode shows no amount.
    struct NativeSubscriptionReviewText {
        let locale: Locale
        let hidden: Bool

        func money(_ value: Money?) -> String {
            guard let value, !hidden else { return "" }
            return Localizer(locale: locale).money(value)
        }

        func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.locale(locale).day().month().year()) ?? ""
        }
    }

    struct NativeSubscriptionDecisionSection: View {
        let points: [SubscriptionDecisionPoint]
        let accounts: [Account]
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                if points.isEmpty { Text.shell("Nothing to decide in the next 60 days.") }
                ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: point.name).font(.headline)
                        sentence(point).font(.subheadline)
                        Text.shell("Decide by \(text.day(point.decideBy))").font(.footnote).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text.shell("Decide in the next 60 days")
            }
        }

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden) }

        private func sentence(_ point: SubscriptionDecisionPoint) -> Text {
            switch point.kind {
            case .trialEnds: return Text.shell("The free trial ends and paid charges start.")
            case .termEnds: return Text.shell("The prepaid or fixed term ends.")
            case .accountExpires(let id):
                let name = accounts.first { $0.id == id }?.name ?? ""
                return Text.shell("The paying account \(name) expires.")
            case .priceChange(let old, let new, let from):
                if hidden { return Text.shell("The price changes on \(text.day(from)).") }
                // The whole percent with its sign, and the narrow space that Russian puts before the percent sign.
                let percent =
                    point.percentChange.map { value in
                        value.formatted(.number.locale(text.locale).sign(strategy: .always()))
                            + (text.locale.language.languageCode == .russian ? "\u{202F}%" : "%")
                    } ?? ""
                let (before, after, day) = (text.money(old), text.money(new), text.day(from))
                return Text.shell("The price changes from \(before) to \(after) (\(percent)) on \(day).")
            case .largeRenewal(let charge, let day):
                if hidden || charge == nil { return Text.shell("The plan renews on \(text.day(day)).") }
                return Text.shell("The plan renews for \(text.money(charge)) on \(text.day(day)).")
            }
        }
    }

    struct NativeSubscriptionChargeCheckSection: View {
        let checks: [SubscriptionChargeCheck]
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !checks.isEmpty {
                Section {
                    ForEach(Array(checks.enumerated()), id: \.offset) { _, check in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: check.name).font(.headline)
                            Text.shell("Expected on \(text.day(check.slot))")
                                .font(.footnote).foregroundStyle(.secondary)
                            result(check.result).font(.subheadline)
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

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden) }

        private func result(_ value: SubscriptionChargeCheckResult) -> Text {
            switch value {
            case .matched(let found): return Text.shell("A record on \(text.day(found.date)) matches.")
            case .amountDiffers(let found, let difference):
                if hidden { return Text.shell("A record on \(text.day(found.date)) has another amount.") }
                let size = (try? difference.isNegative ? difference.negated() : difference) ?? difference
                return difference.isNegative
                    ? Text.shell("A record on \(text.day(found.date)) is \(text.money(size)) less than planned.")
                    : Text.shell("A record on \(text.day(found.date)) is \(text.money(size)) more than planned.")
            case .multiple(let found):
                let days = found.map { text.day($0.date) }.formatted(.list(type: .and))
                return Text.shell("\(found.count) records could match: \(days).")
            case .waiting: return Text.shell("Waiting for the charge.")
            case .notFound: return Text.shell("No matching record.")
            }
        }
    }
#endif
