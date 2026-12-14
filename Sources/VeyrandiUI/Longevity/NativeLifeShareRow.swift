#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeShareText: View {
        let hours: ExactRational
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        private var today: FinancialDate? { longevity?.financialDay(referenceDate) }

        static func text(
            hours: ExactRational, session: NativeLongevitySession?, today: FinancialDate?, locale: Locale
        ) -> String? {
            guard let percent = session?.share(ofHours: hours, on: today)?.percent else { return nil }
            return Localizer(locale: locale).lifeShare(percent)
        }

        static func healthyText(
            hours: ExactRational, session: NativeLongevitySession?, today: FinancialDate?, locale: Locale
        ) -> String? {
            guard let percent = session?.healthyShare(ofHours: hours, on: today)?.percent else { return nil }
            return Localizer(locale: locale).lifeSharePoint(percent.lowerBound)
        }

        var body: some View {
            if !hidden,
                let text = Self.text(
                    hours: hours, session: longevity, today: today, locale: locale)
            {
                LabeledContent {
                    Text(verbatim: text).monospacedDigit()
                } label: {
                    switch longevity?.shareBase(on: today).base ?? .allHours {
                    case .allHours: Text.shell("Share of remaining life time")
                    case .wakingHours: Text.shell("Share of remaining waking time")
                    case .freeHours: Text.shell("Share of remaining free time")
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.lifeShare")
            }
            if !hidden,
                let text = Self.healthyText(
                    hours: hours, session: longevity, today: today, locale: locale)
            {
                LabeledContent {
                    Text(verbatim: text).monospacedDigit()
                } label: {
                    Text.shell("Share of remaining healthy years")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.lifeShare.healthy")
            }
        }
    }
#endif
