#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativeLongevityDraftTests {
        @Test(arguments: [
            ("en_US", "1990"), ("ar_EG", "١٩٩٠"), ("ar_SA", "١٩٩٠"), ("hi_IN@numbers=deva", "१९९०"),
        ])
        func birthYearUsesTheDigitsOfTheLocale(identifier: String, shown: String) {
            let locale = Locale(identifier: identifier)
            let profile = LongevityProfile(country: "DE", birthYear: 1990, choice: .combined)
            var draft = NativeLongevityDraft(profile: profile, locale: locale)
            #expect(draft.birthYear == shown)
            #expect(draft.year(in: locale) == 1990)
            draft.birthYear = "1990"
            #expect(draft.year(in: locale) == 1990)
            draft.birthYear = "19x0"
            #expect(draft.year(in: locale) == nil)
        }
    }
#endif
