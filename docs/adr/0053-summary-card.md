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

- String(localized:locale:bundle:) does not select the translation by its locale argument. Each lookup in Localizer goes through a LocalizedStringResource with its locale set. (`Sources/VeyrandiUI/DesignSystem/Localizer.swift`)
- A period label can end with an abbreviation dot, such as in Russian "сент.". Localizer removes the second dot from each sentence, so a sentence with a date goes through Localizer and not through Text.shell. (`Sources/VeyrandiUI/DesignSystem/Localizer.swift`)

### VeyrandiUI: Money rounding

- Ownership is an exact ratio. Localizer.ownershipPercent keeps the supported scale of the original ratio in its percent text. (`Sources/VeyrandiUI/DesignSystem/Localizer.swift`)
- Original capital amounts keep their exact scale in Localizer.capitalAmount. The scale does not depend on cash entry precision. (`Sources/VeyrandiUI/DesignSystem/Localizer.swift`)
- A remaining basis that does not terminate stays an exact reduced fraction with its currency in Localizer.capitalAmount. (`Sources/VeyrandiUI/DesignSystem/Localizer.swift`)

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

- SummaryChip.capsuleName replaces spaces with U+00A0 and hyphens with U+2011. A word joiner (U+2060) between grapheme clusters closes other break opportunities, such as after "/", after a spaced dash, or between CJK characters. Kerning stays unchanged. (`Sources/VeyrandiUI/DesignSystem/SummaryChip.swift`)
- The capsule form is one unbreakable run with its spaces inside the text, because a text renderer cannot change layout. Its tracking is 0 so that the kerning of the spaces stays. The sentence tracking would replace the kerning. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The chip text of a category has no trailing space. The light has no trailing edge, so a mark after the chip, such as a colon, must be flush to the last letter. A chip with a closed capsule (an account, a trip, Uncategorized, and each chip with Increase Contrast or Reduce Transparency) keeps the trailing space inside the capsule. The paint decides if the chip is open, and the text reads that value, so the two cannot disagree. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The space between the bead and the name has a negative kerning. The glyph run only reserves the place of the bead; the renderer draws the glyph at the bead center. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- SummarySentenceText reads the full environment. It needs it to resolve the dark appearance value of the category color, which is the color of the light in the two appearances; the contrast setting of the environment is not a value that a view can set. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- ChipFitLayout reports the width of the chip and its punctuation as the ideal width. ViewThatFits then keeps the capsule form exactly when the chip fits on one line. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)

### VeyrandiUI: Chip cast

- The cast of a chip change is not a SwiftUI transition. SwiftUI does not update the content of a view that a transition removes: the old sentence stayed complete above the new sentence for the full duration, with an identity change and with a ForEach in a container, and only render effects such as opacity changed. So one animatable view, ChipCastPair, draws the old and the new sentence, and one progress value drives the two. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The old sentence needs the text closure that the caller gave before the change. A view gets only the new closure, so ChipMemory keeps the last entry of each of the two last chips. It is a reference in view state and it is not observable: body writes to it, and an observable write in body would start a new update. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The start of a cast comes from view state: the chip that the view last showed. A flag that body sets could stay set when SwiftUI evaluates body two times before it commits, and the new sentence would then stay at the first frame. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The frame of the chip change removes the animation of the transaction from the pair. With an animation of the caller, the progress moved from 1 back to 0 on the curve of the caller before the cast started. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- With Reduce Motion the view does not ask ChipMemory for the old entry, so no cast plays and the new chip shows at once. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- A space change plays no cast, and the sentence has no code for it. The shell has the identity of the space (`App/NativeAppView.swift`), so the sentence of the new space is a new view with an empty ChipMemory. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- ChipCastPair is not private. A snapshot case draws it with a fixed progress, and that case is the test of a frame of the cast. A UI test cannot see the cast: the old sentence is hidden from assistive technology, so the accessibility tree holds only the new sentence from the first frame. (`Sources/VeyrandiUI/DesignSystem/SummarySentence.swift`)
- The form strings of the largest-share sentences have no chip name. The Difference text then keeps its identity when only the chip changes, and the sentence plays the cast. A change of the state or the form still replaces the view with the opacity transition. (`Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift`)
