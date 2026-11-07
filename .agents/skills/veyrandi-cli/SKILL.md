---
name: veyrandi-cli
description: Exercise Veyrandi business logic from the terminal with the `veyrandi` executable, against the real ledger store in a local book folder, with JSON in and out. Use when a task needs to reproduce, explore, or demonstrate a command, balance, or capture result without the iOS app or a Simulator.
---

# Veyrandi CLI

`swift run veyrandi` is a thin pipe over the Application seams. It opens the same SwiftData ledger adapter as the app, in a book folder that you choose, and prints JSON. It has no UI, no app data, no network. It proves business rules; it does not prove a screen.

## Commands

```sh
swift run veyrandi read                      # the current FinancialEngineRead as JSON
swift run veyrandi commit < command.json     # one LedgerCommand; prints the read after it
swift run veyrandi capture coffee 4.50       # the text parser result, no store needed
```

The book folder is `--book DIR`, then `VEYRANDI_BOOK`, then `.local-output/veyrandi-book`. The first `read` creates `identity.json` (the space and owner) and `ledger.sqlite`. Delete the folder for a fresh book; never point the tool at the app's Application Support data.

`commit` reads one command in the current-format wire JSON, the same shape the app retains for reviewed commands. The basis is the current read, so chained commits need no revision bookkeeping. A rejected command exits 1 with the domain outcome on stderr. A repeated operation ID returns the prior result and prints `replayed <id>` on stderr. Amounts are exact decimal strings in canonical form (`4.50` prints as `4.5`).

## Open an account

Every record carries the book's space. Read it first, then fill the template in [references/open-account.json](references/open-account.json):

```sh
space=$(swift run veyrandi read | python3 -c 'import json,sys; print(json.load(sys.stdin)["basis"]["space"])')
sed "s/SPACE/$space/g" .agents/skills/veyrandi-cli/references/open-account.json | swift run veyrandi commit
```

The template opens a bank account "Source" with 500 EUR on 2026-09-24. Copy its shape for other operations; the wire cases are in `Sources/VeyrandiPersistence/Ledger/LedgerWireCommands.swift`.

## Rules

- A CLI run is reproduction and exploration evidence. A behavior that must stay fixed gets a package test under [test value](../../../docs/testing.md#test-value); the CLI does not replace it.
- Keep books under `.local-output/` or the session scratchpad. Do not commit a book.
- Report the exact command, the input file, and the printed result, not a paraphrase.
- Add a verb only when a task needs a seam the three verbs do not reach; keep it one function call behind the same JSON pipe.
