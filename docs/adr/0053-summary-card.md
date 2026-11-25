# 0053. Decisions in SummaryCard

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Accessibility

- The glyph image is not decorative. A context menu hides the whole item from VoiceOver when its image is decorative. (`Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift`)
- A Button is already one element. Using accessibilityElement(children: .ignore) would wrap it in a second element without the button trait. (`Sources/VeyrandiUI/SummaryCard/DifferenceCard.swift`)

### VeyrandiUI: Hero figure

- HeroFigure.parts replaces a hyphen-minus sign with U+2212. Hidden mode keeps the currency symbol in locale order and shows four dots in place of the number. All figures use the runs of LumenFigureParts, so each figure has one formatter. (`Sources/VeyrandiUI/SummaryCard/HeroFigure.swift`)
- The scale floor is 0.3. A higher floor, such as 0.9, truncates the figure instead of shrinking it. The full height keeps the scale a response to width only. (`Sources/VeyrandiUI/SummaryCard/HeroFigure.swift`)

### VeyrandiUI: Hidden amounts

- In hidden mode, a summary sentence names the subject. It shows no amount, sign, or direction word. (`Sources/VeyrandiUI/SummaryCard/NativeSummarySentences.swift`)

### VeyrandiUI: Localization

- String(localized:locale:bundle:) does not select the translation by its locale argument. Each lookup in Localizer goes through a LocalizedStringResource with its locale set. (`Sources/VeyrandiUI/SummaryCard/Localizer.swift`)
- A period label can end with an abbreviation dot, such as in Russian "сент.". Localizer.endingOnce removes the second dot. (`Sources/VeyrandiUI/SummaryCard/Localizer.swift`)

### VeyrandiUI: Money rounding

- Ownership is an exact ratio. Localizer.ownershipPercent keeps the supported scale of the original ratio in its percent text. (`Sources/VeyrandiUI/SummaryCard/Localizer.swift`)
- Original capital amounts keep their exact scale in Localizer.capitalAmount. The scale does not depend on cash entry precision. (`Sources/VeyrandiUI/SummaryCard/Localizer.swift`)
- A remaining basis that does not terminate stays an exact reduced fraction with its currency in Localizer.capitalAmount. (`Sources/VeyrandiUI/SummaryCard/Localizer.swift`)

### VeyrandiUI: Summary card

- A period with neither income nor expense is the Empty or Future state, so the (nil, nil) case of the sentence cannot occur. (`Sources/VeyrandiUI/SummaryCard/DifferenceSentence+String.swift`)
- A period with neither income nor expense is the Empty or Future state, so the (nil, nil) case of the styled sentence cannot occur. (`Sources/VeyrandiUI/SummaryCard/DifferenceSentence+Text.swift`)
- The owner of DifferencePeriod computes the timing from its clock. The card reads no clock. (`Sources/VeyrandiUI/SummaryCard/DifferenceSummary.swift`)
- The owner prepares DifferenceTotals. The card does no financial arithmetic. (`Sources/VeyrandiUI/SummaryCard/DifferenceSummary.swift`)
- DifferenceTotals.largest lists the categories with the largest expense in name order. A tie gives more than one category. (`Sources/VeyrandiUI/SummaryCard/DifferenceSummary.swift`)
- NativeNetWorthSentence.text is nil when the period of the read does not reach today. The change then would not end at the hero amount. (`Sources/VeyrandiUI/SummaryCard/NativeSummarySentences.swift`)

### VeyrandiUI: Summary card text

- A period text uses U+202F and word joiners (U+2060) around dashes. U+202F alone still allows a line break after an en dash (UAX #14 LB12a), and an em dash allows a break on both sides. (`Sources/VeyrandiUI/SummaryCard/DifferencePeriod+Text.swift`)

### VeyrandiUI: Summary chip

- SummaryChip.capsuleName replaces spaces with U+00A0 and hyphens with U+2011. A word joiner (U+2060) between grapheme clusters closes other break opportunities, such as after "/", after a spaced dash, or between CJK characters. Kerning stays unchanged. (`Sources/VeyrandiUI/SummaryCard/SummaryChip.swift`)
- The capsule form is one unbreakable run with padding inside the text, because a text renderer cannot change layout. Its tracking is 0 so that the edge kerning stays. The sentence tracking would replace the kerning. (`Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`)
- On a dark surface the sticker keyline uses the surface color and the sticker has no shadow, because a black shadow does not show there. (`Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`)
- The prototype blur is 6 pt. SwiftUI measures a shadow by its radius, which is half of the blur, so the radius is 3. (`Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`)
- ChipFitLayout reports the width of the chip and its punctuation as the ideal width. ViewThatFits then keeps the capsule form exactly when the chip fits on one line. (`Sources/VeyrandiUI/SummaryCard/SummarySentence.swift`)
