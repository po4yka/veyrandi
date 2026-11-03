## Context
Rates come only from saved manual rate facts (`NativeCurrencyPreferences.activeRates`); the FX service is not wired into the app. Trips live in the per-book Overview store. The native app has no sync transport and no shared-book space.

## Decisions
- **Converter.** The newest direct rate wins, then the inverse, then a cross through one currency. Results round half-even to the minor units of the target. A rate older than 4 days shows its age; it is still used. No rate shows "No rate", never a rate of one. An entered rate applies to one calculation only and is not saved. The converter adds no record.
- **Travel currency.** A trip field. It changes no record and not the reporting currency. A new record started from the trip uses an active account in that currency; the account picker stays the override.
- **Shared balance.** Stored on the trip: people (the first is you), a payer per linked record (default you), and confirmed settlements. Each expense minus refund splits equally in minor units; the first people take the remainder. Balances stay per currency, without conversion. Settle up proposes the fewest transfers (largest debtor pays largest creditor) and, on Confirm, stores them as a settlement. It writes no ledger transaction. Unlinking a record drops its payer; a restore remaps payer keys with the links.
- **Edit conflict.** When the saved version of the edited record differs from the version the form opened, the form shows the choice. "Keep mine" proves through the receipt lookup that the stale command was not accepted, rebases the edit on the newer version, and saves the same inputs. "Keep the other change" discards the edit. A removed record offers only the second choice.
- **Sync marker.** `NativeLedgerSession.waitingToSync` holds record identities that a sync transport marks and confirms. No transport exists, so the marker does not show in this build. It never shows from guesses.
- **Screens and effects.** The calendar, What's new, and story screens, and the shader modifiers, follow the mockups. The shader modifiers switch off with `isEnabled:`, so layout and identity stay the same, and Reduce Motion gives a still result.

## Risks
- The Metal Toolchain is not installed on the build machine, so the `.metal` source is parked outside the target. Until it is compiled into the VeyrandiUI bundle, the effects do nothing at run time.
- The sync marker has no producer until a sync transport exists.
