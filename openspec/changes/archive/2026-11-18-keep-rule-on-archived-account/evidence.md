# Evidence

The form is iOS-only code, so no package test covers it. The iOS Simulator build compiles it. No screen was run.

| Scenario | Evidence |
| --- | --- |
| Edit of a rule on an archived account | Source: `NativeRepeatingPaymentForm.units` holds the active accounts and the account that the form loaded; `currency` and `prepare()` read the same list. |
| New rule | Source: `loadedUnit` is set only from `NativeOccurrenceCommands.editInput` of an existing rule. |
