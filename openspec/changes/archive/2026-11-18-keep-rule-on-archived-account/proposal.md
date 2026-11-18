# Proposal

## Why

The form of a repeating payment listed active accounts only. A rule whose account was archived later had no account in the form, so an edit could not be saved, and the text named other fields. The Application layer accepts the account. No document stated the rule.

## What Changes

- The form of an edit offers the account of the rule also when that account is archived, with the mark `Archived`.
- The form of a new rule offers active accounts only, as before.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: a new requirement states that a rule on an archived account stays editable on that account.

## Impact

`Sources/VeyrandiUI/Planning/NativeRepeatingPaymentForm.swift` and one String Catalog entry in English and Russian. No stored format changes.
