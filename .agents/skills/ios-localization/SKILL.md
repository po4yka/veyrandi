---
name: ios-localization
description: Add, change, review, and test interface strings in Veyrandi with String Catalogs, for the English and Russian interfaces. Use when a change adds or edits visible text, a plural or count phrase, a sentence with styled spans, an Info.plist usage description, mockup copy that moves to SwiftUI, or a locale test.
---

# Veyrandi localization

The first release has an English and a Russian interface (F-083). This skill
states how strings move through the String Catalogs, the code, and the tests. It
does not own the copy rules. These sources do:

| Rule | Owner |
| --- | --- |
| Copy: EN and RU sentence case; no EN em dash, RU keeps its dash; RU native words, lowercase «вы»; whole phrases with case and plural forms; no joined parts; no case change in code; names stay as typed | [DESIGN.md](../../../DESIGN.md) section 2, design default for copy |
| Summary sentence: one string with typed placeholders, span order can change, a count is its own plural phrase | DESIGN.md section 4, summary sentence card |
| Localized dates, separators, currency, plurals, reading direction | DESIGN.md section 11 |
| Languages, markets, user-defined names, ISO currency identity | [F-083](../../../docs/features/experience/f-083-locale-calendar-currency.md) |
| Bundle language declaration | [application structure](../../../docs/architecture/application-structure.md) |
| Locale launch and test lanes | [testing](../../../docs/testing.md) |

Route money amounts and percents of money to
[ios-amount-display](../ios-amount-display/SKILL.md). Show dates and plain
counts with a system `FormatStyle` in the person's locale and calendar
(DESIGN.md section 11, F-083); never build them from translated parts. Route
tone and wording to [ux-writing](../ux-writing/SKILL.md); DESIGN.md wins when
they differ.

## Catalogs

Find every catalog with `rg --files -g '*.xcstrings'`. Each catalog belongs to one target:

| Catalog | Target and holds | How a string finds its table |
| --- | --- | --- |
| `Sources/VeyrandiUI/Resources/Localizable.xcstrings` | `VeyrandiUI` package: all interface strings of the shared UI | Package resource (`.process("Resources")`, `defaultLocalization: "en"` in `Package.swift`). See [Load a string](#load-a-string) |
| `App/InfoPlist.xcstrings` | App: Info.plist values such as the display name and usage descriptions | The system reads it for the app bundle. It declares `en` and `ru`. Without it, a Russian launch stays English |
| `Widgets/InfoPlist.xcstrings` | Widget extension: Info.plist values | The system reads it for the widget bundle |
| `Widgets/Shared/SystemSurfaces.xcstrings` | Widgets, Live Activity, and system surface text | `LocalizedStringResource(value, table: "SystemSurfaces", locale:, bundle: .main)` in `Widgets/Shared/SystemSurfaceText.swift`. Use `SystemSurfaceText`; a bare `Text` misses this table |
| `App/SystemSurfaces/AppIntents.xcstrings` | App Intents: titles, descriptions, parameters | `LocalizedStringResource("…", table: "AppIntents")` at each intent declaration |
| `App/SystemSurfaces/AppShortcuts.xcstrings` | App Shortcuts (`VeyrandiShortcuts` in `App/SystemSurfaces/Intents`) | This skill has no verified route for it. Check how Xcode builds the table before you add a phrase |
| `Share/Localizable.xcstrings` | Share extension (`ShareViewController.swift`) | This skill has no verified route for it. Check at the call site that a string localizes before you add one |
| `SnapshotTests/Localizable.xcstrings` | Snapshot tests: synthetic test data | Test data, not app copy |

Keys are
the English source text, for example `"Add transaction"`. Use an explicit dotted
key only when two strings share one English format, as
`label.hidden.period` does. Format details are in
[catalog format](references/catalog-format.md).

## Load a string

`VeyrandiUI` is a Swift package, so a bare `Text("Add")` looks in the main bundle
and misses the package catalog. The code uses three paths:

- Shell views: `Text.shell("Add")` in `Sources/VeyrandiUI/Chrome/ShellText.swift`. It reads
  `VeyrandiTypography.localizationBundle`, which falls back to the main bundle
  when the package bundle is missing.
- Summary card views: `Text("…", bundle: .module)`.
- Strings for an explicit locale, outside a view: `Localizer` in
  `Sources/VeyrandiUI/SummaryCard/Localizer.swift`. It builds a `LocalizedStringResource` with the
  locale and the bundle, because `String(localized:locale:bundle:)` does not
  select the translation by its locale argument.

`VeyrandiTypography.swift` states that `Bundle.module` stops the process when
the bundle is missing; the summary card still uses `.module`. Use `Text.shell` or
`localizationBundle` for new views, and report the difference when you touch
summary card code.

## Write a string

1. Write the English source in code as one whole phrase. Put each value in the
   phrase with interpolation, so Xcode makes a placeholder (`%@`, `%lld`).
2. Do not build a sentence from parts with `+`, `joined()`, or several `Text`
   values side by side. Russian changes the order and the case of the parts.
3. Style a value inside a sentence with `Text` interpolation, as
   `DifferenceSentence+Text.swift` does. The sentence stays one catalog entry.
4. A count of things uses a plural variation. Russian uses `one`, `few`,
   `many`, and `other`. The Russian form can also depend on the case that the
   phrase needs: `%lld categories` uses the genitive forms in the catalog.
5. A name that a person entered goes in as `Text(verbatim:)` or a `%@` value. It
   is never a key, and code does not decline or change its case.
6. Add a comment to a new entry when the English alone does not state where the
   text shows or what a placeholder holds. Find the
   entries that have one with `rg -n -B2 '"comment"' Sources/VeyrandiUI/Resources/Localizable.xcstrings`. Xcode 27 marks a string with the comment "do not translate" as
   Don't Translate in the catalog.
7. Add the entry with `en` and `ru` values. Keep the placeholders the same in
   both. In Russian, use positional placeholders (`%1$@`, `%2$@`) when the order
   changes.

For Info.plist text (usage descriptions, the display name), declare the key in
`project.yml`, where the `INFOPLIST_KEY_*` settings are, and add the `en` and
`ru` values under the same key in `App/InfoPlist.xcstrings`. A new protected
resource also needs [ios-privacy](../ios-privacy/SKILL.md).

## From a mockup

The mockups keep draft copy in `L10N` (tab names), `RU_COPY` with `tr()`
(English text to Russian), `L2` pairs, and `MESSAGES` with `msg()` (whole
sentences with `{name}` placeholders). Use
[ios-mockup-implementation](../ios-mockup-implementation/SKILL.md) for the
screen. For its strings:

- Take a `MESSAGES` sentence as one entry. Change each `{name}` to an
  interpolated value. Check the Russian order and use positional placeholders.
- The mockup Russian is a draft. Check it against the DESIGN.md copy rules
  before you add it.
- Do not copy JavaScript that joins text, for example a date range built from a
  day and a translated month. Use a format style.

## Review

Read each new or changed Russian value in context: grammar, case after the
preposition, plural forms with 1, 2, 5, 11, and 21, and the order of placeholders.
Check that no value has an exclamation mark or an emoji (DESIGN.md section 2).
Xcode 27 Generate Translations asks an agent to translate catalog strings. Treat
its Russian as a draft and review each value in the same way. Details and the locale checks are in
[review and testing](references/review-and-testing.md).

## Checks

- `./tools/check.sh` runs the package tests. `CatalogTests` checks that each key
  of the package catalog has `en` and `ru`. `ShellCatalogTests` checks the shell
  keys: English equals the key, equal placeholders in both languages, the manual
  extraction state, no exclamation mark or emoji, and Russian lookups.
  `DifferenceRussianTests` checks Russian sentences and plural forms with counts.
- Add a resolution test for a new key family to `ShellCatalogTests` or next to
  the feature tests, with `Localizer` and both locales, and counts for a plural.
- When text in a view changes, run the Russian UI or snapshot case for that view
  ([testing](../../../docs/testing.md)). A string test does not prove layout.
