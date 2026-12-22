# Generated look research

Date: 2026-12-22. Status: a dated research record, not a rule. [DESIGN.md](../../DESIGN.md) owns the decisions and the [taste review](../../.agents/skills/design-review/references/taste-review.md) owns the checks.

Question: what makes a modern iOS app feel AI-generated, and what makes it slop?

## Answer

These are two different problems, and an app can have one without the other.

- **Generated feel** is a look that nobody chose. The screen is a set of defaults that would stay the same if the subject of the app changed. No single color or shape causes it.
- **Slop** is a screen that claims more than the app does: invented data, a control with no result, a missing empty or error state, a described feature that is not built.

This split is a conclusion of this study, not a quoted definition. The nearest primary source is Anthropic's design guidance for its own models, which calls the common traits "defaults rather than choices" [1].

Three results support it:

1. The famous tells do not work on iOS code. Purple, gradients, emoji, greetings and entrance animations are not clearly more frequent in the 2026 SwiftUI projects than in projects from before ChatGPT (see [Measurement](#measurement)).
2. The tells move. Anthropic's current list starts with a cream background, a serif display face and a terracotta accent [1]. A public SwiftUI "anti-slop" skill recommends almost that palette as the cure [2]. A list of banned looks goes out of date and then makes the next default.
3. The look is not the same as poor usability. In a blind test, 92 students rated five AI-made and five human-made desktop prototypes. An AI-made one had the highest overall score, two human-made ones had the lowest, and the authors found no consistent advantage for either group [3].

## What to look for on iOS

The order is a judgment from the evidence in this record. "Measured" means that the pattern separated the two periods in the code sample after the size check.

| Sign | Why it reads as generated | Evidence |
| --- | --- | --- |
| The screen passes the swap test: another app's name and data fit with no change | The layout came from the category, not from the subject | Primary guidance [1]; a study of 120 generated web interfaces reports that look and layout converge while color varies more [4] |
| Decoration takes the place of information: low-opacity tints, sparkles, a tinted icon tile on each row | Each part adds finish and none adds a fact | Tints and sparkles measured; the icon tile is weaker |
| A gray secondary line under each label | The text explains the interface because the layout does not | Secondary-color text is measured; the reason is an inference |
| Equal emphasis: each section is the same rounded card with the same radius and gap | Nothing says what matters first | Primary guidance [1]; native list [5] |
| An AI action on each card | The feature is shown where it is possible, not where it is useful | Inference; the sparkles symbol was in 0 of 30 old projects and in about two of three new ones |
| The app claims what it does not do | The text was generated apart from the behavior | About 25 % of the stated design reasons in the 120 interfaces were not built, and 34 % for functional ones [4] |
| Platform parts are rebuilt: a custom tab bar, header or centered modal; content behind the keyboard; a spinner that replaces content | The pattern came from the web | Native list from Expo for React Native apps [5] |
| Liquid Glass on content | The new material is used as decoration | Apple keeps it for controls and navigation, and tells developers to use it sparingly [6] |
| An onboarding carousel before the first useful screen | It is the expected first step, not a needed one | Apple asks for a fast and optional flow [7]; native list [5] |

**Weak signs.** Do not call a screen generated because of a purple gradient, a card, a rounded corner, an emoji or a shadow alone. Established finance apps in the AppLlama library use them: Buddy has a purple gradient header over a white card, and another budget app has a grid of pastel tiles with round icons.

**Not signs.** System lists, SF Symbols, the system font and accessibility labels are not evidence of AI use. Accessibility modifiers were the strongest difference in the sample, and they are more frequent in the new code.

## Measurement

**Method.** Public SwiftUI app projects came from the GitHub search, with the same search words in four date windows for each period. A project needed an Xcode project and at least 8 view files, with one project per owner. Of the 120 selected projects, 112 could be read, and those with less than 400 lines were dropped. The script read up to 40 view files from each project, counted 31 patterns with regular expressions, and divided by the number of code lines.

| Group | Projects | Code lines | Created |
| --- | --- | --- | --- |
| 2026, with agent files such as `CLAUDE.md` or `AGENTS.md` | 37 | 342,828 | 2026-02 to 2026-08 |
| 2026, with no agent files | 37 | 228,901 | 2026-02 to 2026-08 |
| Before ChatGPT (last push before 2022-11-30) | 30 | 36,984 | 2020-07 to 2022-06 |

The value is the chance that a random 2026 project uses the pattern more often than a random old project. 0.50 means no difference. The brackets hold a 95 % bootstrap interval. The last column repeats the comparison with projects of a similar size (17 new, 19 old), because the 2026 projects are five to seven times larger.

| Pattern | All projects | Similar size |
| --- | --- | --- |
| Accessibility modifiers (includes test identifiers) | 0.98 [0.93, 1.00] | 0.93 [0.82, 1.00] |
| Secondary-color text | 0.81 [0.74, 0.88] | 0.80 [0.64, 0.93] |
| Color at 5 % to 25 % opacity | 0.81 [0.71, 0.90] | 0.70 [0.53, 0.85] |
| Sparkles or wand symbol | 0.82 [0.77, 0.88] | 0.68 [0.56, 0.79] |
| SF Symbols | 0.67 [0.56, 0.78] | 0.72 [0.53, 0.88] |
| Symbol on a tinted tile | 0.78 [0.70, 0.85] | 0.63 [0.50, 0.75] |
| Capsule | 0.81 [0.69, 0.90] | 0.61 [0.43, 0.77] |
| Card or tile view type | 0.63 [0.46, 0.77] | 0.57 [0.42, 0.72] |
| Purple or indigo | 0.57 [0.49, 0.66] | 0.52 [0.39, 0.67] |
| Emoji in text | 0.55 [0.46, 0.63] | 0.51 [0.39, 0.63] |
| Greeting | 0.43 [0.35, 0.51] | 0.48 [0.37, 0.56] |
| Gradient | 0.57 [0.44, 0.69] | 0.43 [0.28, 0.60] |
| Entrance animation | 0.49 [0.41, 0.56] | 0.42 [0.32, 0.50] |
| Shadow | 0.43 [0.29, 0.56] | 0.30 [0.14, 0.46] |

**Limits.**

- The sample compares two periods, not AI with human work. The two 2026 groups are almost the same: most patterns are near 0.50 between them. Either most projects with no agent file also used AI, or the style of the period changed. This data cannot tell which.
- An agent file shows that a project was prepared for an agent. It does not show how much code the agent wrote.
- Most projects are small and have few stars. They are not App Store apps.
- The counts read code, not rendered screens. A single gradient behind a full screen counts as one.
- The comparison covers 31 patterns, so a result with an interval close to 0.50 can be chance.

## Why it matters for release

Apple changed App Review guideline 4.3(b) in June 2026. In crowded categories, a new app must be meaningfully different, and an app that is not improved or does not attract customers can be removed [8]. Press reports quote Apple that it has no rule against AI-built apps (seen in a search summary only). Finance is not in the list of crowded categories that the reports name. The review risk is sameness, not the tool.

## Veyrandi against these signs

The code counts are from the checkout of 2026-12-22, which also held uncommitted work. The screens are captures of 2026-12-21, from before pull requests #220 to #224. No current build was rendered for this study.

**Clear.** The app has no sparkles symbol, no purple or indigo system color, no emoji, no greeting and no `repeatForever` animation in its SwiftUI code. The 4,121 catalog strings have no exclamation mark and no em dash in English. The thread charts, the split figures and the money-as-time switch come from the subject, so the Overview would not fit another app without a change.

**To examine.**

1. **The AI action repeats on Analytics.** The root can show "Ask about this" three times: under Week over week and under Subscriptions a year ([NativeAnalyticsRootRows.swift](../../Sources/VeyrandiUI/Analytics/NativeAnalyticsRootRows.swift)), and in the insight ([NativeOverviewInsightSection.swift](../../Sources/VeyrandiUI/WorkInsights/NativeOverviewInsightSection.swift)). The captured toolbar also has an AI button. One action per screen would remove the repeat. No check in the taste review covers this. Changed on 2026-12-22 after this study: the root keeps only the AI item of the toolbar, and the pages behind the cards have the action ([decision log](decision-log.md)).
2. **Joined facts in one line.** 49 catalog strings join facts with a middle dot, and the captured Capital lead shows three facts in one line: "Net worth · Estimate · As of Sep 24". Anthropic lists such lines as a web tell [1]. The evidence for iOS is weak, so look at the root leads only.
3. **The tinted category tile on each transaction row.** This is an owner decision (section 2, 2026-10-05) and the icon names the category, so it is not a finding. Do not let the tile spread to rows that have no category.

The taste review already covers the swap test (C8), dead controls (A6), equal cards (A4), row chips (A13) and glass on content (T3).

## Sources

1. Anthropic, `frontend-design` skill, `anthropics/skills` on GitHub, read 2026-12-22. It is about web design.
2. `wholiver/swiftui-design-skill` on GitHub, read 2026-12-22. An opinion with no measurement.
3. Romero and others, [Usable but Conventional](https://arxiv.org/html/2605.15124), preprint, May 2026. Desktop prototypes; the raters were students, and one researcher made all the human prototypes.
4. Imteyaz and others, [Design Theater](https://arxiv.org/html/2607.22928), v2, July 2026. Five tools, 24 tasks, web only, with no human reference set for sameness.
5. Expo, `native-slop.md` in `expo/skills` on GitHub, read 2026-12-22. A practitioner list that says a card, a font or a gradient is not a defect by itself.
6. Apple, [Human Interface Guidelines: Materials](https://developer.apple.com/design/human-interface-guidelines/materials), read from a local copy of 2026-06-26.
7. Apple, [Human Interface Guidelines: Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), read from a local copy of 2026-04-14.
8. [MacRumors](https://macrumors.com/2026/06/09/app-store-guidelines-low-quality-apps/) and [9to5Mac](https://9to5mac.com/2026/06/09/apple-tightens-app-review-guidelines-against-apps-that-do-not-add-value-to-the-app-store/), 2026-06-09. Apple's own page did not load, so check it before a release decision.

Also read: Shin and others, [Interrogating Design Homogenization in Web Vibe Coding](https://arxiv.org/html/2603.13036v1), a conceptual paper on the web; and [60 signs of AI slop](https://supercharge.design/blog/60-signs-of-ai-slop-in-ui-design), an opinion list for the web. Seven other practitioner pages and OpenAI's frontend guide could not be opened. No source was found that tests whether people can recognize an AI-built iOS app.

The script, the project list and the counts are in `.local-output/generated-look-study/` on the machine that ran the study. They hold counts only, with no source code.
