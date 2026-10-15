# Review and testing

## Review a Russian value

For each new or changed value, check:

- **Phrase.** It is one whole sentence or label. No part is built in code.
- **Case.** The word after a preposition or a verb has the right case. A count
  phrase has the case that its context needs, in each plural form.
- **Plural forms.** Read the value with 1, 2, 5, 11, and 21. Russian `one`
  covers 1 and 21; `few` covers 2 to 4 and 22 to 24; `many` covers 0, 5 to 20,
  and 25 to 30.
- **Placeholders.** The same set as in English. Positional numbers where the
  order changes. A name that a person entered sits where its form stays as
  typed, for example after a colon or a Russian dash (DESIGN.md section 4).
- **Copy rules.** Sentence case in EN and RU, no em dash in EN, native words,
  lowercase «вы», no exclamation mark, no emoji (DESIGN.md section 2).
- **Line breaks.** A dash does not start a line, a separator dot does not start
  or end a line, and a date does not break between its day and its month
  (DESIGN.md section 4). Use a
  no-break space (`\u{00A0}`) where the source does, as the difference label
  does around its separator dot.
- **Length.** Russian text is often longer. Check the layout at one larger text
  size with the Russian value.

Report a value that the copy rules do not cover as a question for the owner.

## Locale in tests

| Layer | How it selects Russian | Example |
| --- | --- | --- |
| Package tests (Swift Testing) | `Localizer(locale: Locale(identifier: "ru_RU"))` | `Tests/VeyrandiShellTests/ShellCatalogTests.swift` |
| Snapshot tests | `.environment(\.locale, Locale(identifier: "ru_RU"))` on the view | `SnapshotTests/DifferenceCardSnapshotTests.swift` |
| UI and e2e tests | Launch arguments `ShellLaunch.russian`: `-AppleLanguages (ru) -AppleLocale ru_RU` | `UITests/ShellUITestSupport.swift` |

A UI launch in Russian needs the `ru` declaration in `App/InfoPlist.xcstrings`.
A snapshot case sets the locale on the view only. A check of system controls
in Russian needs a UI test launch.

A UI test finds a tab by its position and its label in both languages; it does
not depend on identifiers for tabs ([testing](../../../../docs/testing.md)).
Shell identifiers (`shell.<area>.<element>`) do not depend on the language. Keep
identifiers out of the catalog.

## Existing catalog tests

- `Tests/VeyrandiCardTests/CatalogTests.swift`: each key of the package catalog
  has an `en` and a `ru` localization.
- `Tests/VeyrandiShellTests/ShellCatalogTests.swift`: for the listed shell keys,
  English equals the key, Russian is not empty, the placeholders are equal, the
  extraction state is manual, there is no exclamation mark or emoji, and the
  Russian lookups resolve.
- `Tests/VeyrandiCardTests/DifferenceRussianTests.swift`: the Russian summary
  sentences, including plural forms with several counts (for example 1, 3, and 5
  records, and 3, 5, and 21 categories), and a test that no Russian form falls
  back to English. Use it as the model for a new plural phrase.

No test checks `App/InfoPlist.xcstrings` or the snapshot catalog. Add a
resolution test with the counts 1, 2, 5, 11, and 21 when a plural entry is new.

## Pseudolanguages

Xcode 27 offers pseudolanguages in the App Language menu of the scheme run options:
Double-Length, Accented, Bounded String, Tall, Right-to-Left, and Right-to-Left
with Right-to-Left strings. Use Double-Length and Bounded String to find text
that does not wrap or that is built in code. The scheme also has an option to
show strings that are not localized. These are manual checks; no repository lane
runs them. The first release has no right-to-left language (F-083), so a
right-to-left check is optional.

Xcode 27 previews can show the UI in another localization. Use this for a quick
look at the Russian text; it does not replace the Russian UI or snapshot case.
