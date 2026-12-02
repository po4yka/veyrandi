#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLifeShareText: View {
        let hours: ExactRational
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        static func text(
            hours: ExactRational, session: NativeLongevitySession?, today: FinancialDate?, locale: Locale
        ) -> String? {
            guard let percent = session?.share(ofHours: hours, on: today)?.percent else { return nil }
            return Localizer(locale: locale).lifeShare(percent)
        }

        var body: some View {
            if !hidden,
                let text = Self.text(
                    hours: hours, session: longevity, today: NativeFinancialDay.current(referenceDate), locale: locale)
            {
                LabeledContent {
                    Text(verbatim: text).monospacedDigit()
                } label: {
                    Text.shell("Share of remaining life time")
                }
                .accessibilityIdentifier("native.lifeShare")
            }
        }
    }
#endif
