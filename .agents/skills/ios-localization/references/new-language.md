# Add an interface language

Use this file when you add a language to the app or complete one. The language code is the String Catalog code, for example `de`, `pt-BR`, or `zh-Hant`.

## Translate

1. Write the money words first, in `docs/design/word-list/<code>.md`: one word for each idea of `docs/design/word-list.md`. Give the form of address, the quotation marks, and the names of the tabs. Keep it short; it is the one source for these words in the language.
2. `python3 tools/xcstrings_language.py missing <code>` prints each entry without the language as one JSON line, with the English value, the Russian value, and the comment. The English text is the source. The Russian value shows the meaning when the English is ambiguous.
3. Write the results as JSON lines `{"catalog", "key", "value"}` and run `tools/xcstrings_language.py apply <code> FILE...`. A value is a string, an object of plural forms, or a complete localization object with substitutions. Keep the work files outside Git.
4. Run `tools/xcstrings_language.py check <code>`. It must report no fault.

Find the call site when a short text can be a noun or a verb, or a state or a command. Read the values by screen after the translation, not only by row: the same idea keeps the same word, and the text of a button agrees with the text of its alert.

## Rules of the text

- Translate the meaning. Use the words that Apple uses in the language for system functions such as Settings, Shortcuts, Face ID, and widgets.
- Keep `Veyrandi`, names of products, ISO currency codes, and the placeholders. Use positional placeholders when the order changes.
- Use the plural forms of the language. Japanese, Korean, Chinese, Indonesian, Vietnamese, and Thai have only `other`. Russian, Polish, and Ukrainian have `one`, `few`, `many`, and `other`. Arabic has all six. Hebrew has `one`, `two`, and `other`.
- Do not use an exclamation mark or an emoji. Use the punctuation, the quotation marks, and the letter case that are normal in the language. Sentence case applies where the language has letter case.
- A text on a button, a tab, or a widget must stay near the length of the English or the Russian text. Prefer a shorter natural word to an abbreviation.
- Each App Shortcut phrase keeps `${applicationName}` and sounds natural when a person says it.

## Adapt the app

The catalogs do not hold everything. Check these for the language:

- The capture parsers in `Sources/VeyrandiApplication/Capture` and the import readers in `Sources/VeyrandiApplication/Import`: words for dates, amounts, currencies, and columns.
- The amount check of the analysis in `Sources/VeyrandiApplication/Analysis/NativeConversationAmountCheck.swift`.
- Code that joins or changes text: letter case, the space before a percent sign, separators, and initials for a monogram.
- Text that depends on the width of Latin or Cyrillic letters.

## After a merge of main

All languages are in the same catalog entries, so Git reports conflicts when two language branches meet. Do not resolve them by hand. Take the catalogs of `main` and copy your language again:

```sh
git merge origin/main
git checkout --theirs -- $(git diff --name-only --diff-filter=U -- '*.xcstrings')
python3 tools/xcstrings_language.py take <code> ORIG_HEAD
python3 tools/xcstrings_language.py missing <code>
```

`ORIG_HEAD` is your branch before the merge. Translate the entries that the last command prints. Resolve conflicts in other files as usual.
