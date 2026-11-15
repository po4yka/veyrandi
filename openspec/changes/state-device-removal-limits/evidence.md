# Evidence

2026-11-15, uncommitted tree on `main` at `13f92c02`.

| Check | Result |
| --- | --- |
| `./tools/openspec.sh validate state-device-removal-limits --strict --no-interactive` | valid |
| `npm run spec:check` | 0 blocking issues |
| `swiftlint lint --strict` and `swift-format lint --strict` on `NativeSyncReviewSections.swift` | exit 0 |
| `swift test --filter 'ShellCatalogTests\|CatalogTests' -Xswiftc -warnings-as-errors` | builds; `CatalogTests` fails on 30 keys without English and Russian values, all added by `a1932d64` (0 before it, 30 at HEAD, none from this change) |
| `python3 tools/screen_text_lint.py --check` | fails on two chart-key strings, both added by `a1932d64`; the two new sentences pass |

The confirmation is now two catalog sentences joined as `Text`, because one literal exceeded the
120-character line limit:

- "It stops sync and deletes its keys when it next connects." / «При следующем подключении оно
  прекратит синхронизацию и удалит свои ключи.»
- "Someone who has it can ignore this and keep reading and changing this space." / «Тот, у кого
  оно, может это проигнорировать и дальше читать и менять это пространство.»

Not run: the app on the Simulator (the dialog text was not seen rendered), and `tools/check.sh`,
which fails on the two pre-existing problems above.
