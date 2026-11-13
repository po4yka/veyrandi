# String Catalog format

A `.xcstrings` file is JSON. Edit it in the Xcode String Catalog editor when you
can. When you edit the JSON by hand, keep the key order and the indentation of
the file, and open it in Xcode once to check that it loads.

## Top level

```json
{
  "sourceLanguage" : "en",
  "strings" : { "<key>" : { ... } },
  "version" : "1.0"
}
```

## Plain entry

An entry from `Sources/VeyrandiUI/Resources/Localizable.xcstrings`:

```json
"Cancel" : {
  "comment" : "Button that asks the owner of a running task to cancel it.",
  "extractionState" : "manual",
  "localizations" : {
    "en" : { "stringUnit" : { "state" : "translated", "value" : "Cancel" } },
    "ru" : { "stringUnit" : { "state" : "translated", "value" : "Отменить" } }
  }
}
```

Each entry in the app catalogs uses `extractionState: manual`, and
`ShellCatalogTests` checks it for the shell keys. With Xcode 27, the compiled
`en.lproj/Localizable.strings` also keeps an English value that equals its key.
The catalog tests read the source file because they check `extractionState` and
the placeholders, which only the source file has, and the `en` and `ru` values.

## Plural entry

The whole value varies by plural. English uses `one` and `other`. Russian uses
`one`, `few`, `many`, and `other`. This shape is in the package catalog:

```json
"%lld records in %@" : {
  "localizations" : {
    "en" : { "variations" : { "plural" : {
      "one" :   { "stringUnit" : { "state" : "translated", "value" : "%lld record in %@" } },
      "other" : { "stringUnit" : { "state" : "translated", "value" : "%lld records in %@" } }
    } } },
    "ru" : { "variations" : { "plural" : {
      "one" :   { "stringUnit" : { "state" : "translated", "value" : "%lld операции в %@" } },
      "few" :   { "stringUnit" : { "state" : "translated", "value" : "%lld операций в %@" } },
      "many" :  { "stringUnit" : { "state" : "translated", "value" : "%lld операций в %@" } },
      "other" : { "stringUnit" : { "state" : "translated", "value" : "%lld операции в %@" } }
    } } }
  }
}
```

The Russian forms follow the case that the phrase needs. Here the count follows
a phrase that takes the genitive, so `one` is «операции», not «операция».

## Substitution: a plural part of a longer sentence

When only a part of a sentence varies, use a substitution. The value names it
with `%#@name@`, and the substitution states the argument number, the format,
and the variations. Inside a variation, `%arg` is the value. This shape is from a
summary sentence prototype catalog in the owner's checkout:

```json
"en" : {
  "stringUnit" : { "state" : "translated",
    "value" : "You earned %1$@ and spent at least %2$@ this month. %#@accounts@ no exchange rate, so the difference is incomplete." },
  "substitutions" : { "accounts" : {
    "argNum" : 3, "formatSpecifier" : "lld",
    "variations" : { "plural" : {
      "one" :   { "stringUnit" : { "state" : "translated", "value" : "%arg account has" } },
      "other" : { "stringUnit" : { "state" : "translated", "value" : "%arg accounts have" } }
    } }
  } }
}
```

DESIGN.md section 4 asks that a count is its own plural phrase that no verb
depends on. Prefer that shape; it often removes the need for a substitution.

## Device variation

The editor can vary a value by device (Vary by Device). Use it only when the
interaction differs, for example a pointer word on iPad. No catalog entry uses it
now. Create it in the Xcode editor; this reference does not state the JSON keys.

## Placeholders

| Swift value in interpolation | Placeholder |
| --- | --- |
| `String`, `Text`, `AttributedString` | `%@` |
| `Int` | `%lld` |

In Russian, number placeholders by position (`%1$@`, `%2$@`) when the order
changes. Count the lines that do this with `rg -c '%[0-9]+\$' Sources/VeyrandiUI/Resources/Localizable.xcstrings`. Keep the same set
of placeholders in both languages; `ShellCatalogTests` checks it for the shell
keys.

## Build settings

- `project.yml` sets `STRING_CATALOG_GENERATE_SYMBOLS: "YES"`. The current
  `VeyrandiUI` code uses string literal keys, not generated symbols.
- `project.yml` sets no other localization option. The generated project lists
  `Base`, `en`, and `ru` as known regions, and `en` as the development region.
  Do not edit `Veyrandi.xcodeproj`; change `project.yml` and regenerate.
- `Package.swift` sets `defaultLocalization: "en"` and processes the resources
  folder that holds the package catalog.
