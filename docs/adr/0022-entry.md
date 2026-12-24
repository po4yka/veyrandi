# 0022. Decisions in Entry

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Account funding

- Credit and investment accounts never fund plans. Nil keeps the current setting. (`Sources/VeyrandiApplication/Entry/NativeAccountSetup.swift`)

### VeyrandiApplication: Account setup

- Stable setup identities survive a retry. The app supplies the instant and the parsed exact opening. (`Sources/VeyrandiApplication/Entry/NativeAccountSetup.swift`)

### VeyrandiApplication: Duplicate detection

- The form shows a hint and still saves. The record that it edits or repeats is not a duplicate. With amount arithmetic the hint reads the sum. A transfer is a duplicate of a transfer out of the same account; the return transfer is a separate entry. (`Sources/VeyrandiApplication/Entry/NativeEntryDuplicate.swift`)

### VeyrandiApplication: Entry defaults

- Presentation preference belongs to this person and app. Account and category choices keep their space scope. (`Sources/VeyrandiApplication/Entry/NativeEntryDefaults.swift`)
- Settings validates the exact active unit before it accepts the preference. (`Sources/VeyrandiApplication/Entry/NativeEntryDefaults.swift`)

### VeyrandiApplication: Entry form

- The link to the plan stage waits in the draft until the record is accepted. (`Sources/VeyrandiApplication/Entry/NativeEntryDraft.swift`)
- A prepared command freezes both the reviewed inputs and their original account basis. (`Sources/VeyrandiApplication/Entry/NativeEntryDraft.swift`)
- A nil place keeps the place of the earlier record. A new place stays in the draft until save. (`Sources/VeyrandiApplication/Entry/NativeEntryDraft.swift`)
- A transfer never has a foreign currency. (`Sources/VeyrandiApplication/Entry/NativeEntryDraft.swift`)
- A simple event can be corrected without dropping retained payee, place, exclusion or classification. (`Sources/VeyrandiApplication/Entry/NativeEntryEditing.swift`)
- The simple form must represent every original part before it can edit or repeat an event. (`Sources/VeyrandiApplication/Entry/NativeEntryEditing.swift`)
- A refund is not editable in the form. A purchase counts its refund records against its limit, and the form cannot see that link. (`Sources/VeyrandiApplication/Entry/NativeEntryEditing.swift`)
- A repeat draft copies the record as it was when the person chose it. A later edit or Trash of that record does not block the copy. Core checks each copied reference in this book. (`Sources/VeyrandiApplication/Entry/NativeEntryPreparation.swift`)
- A transfer has no Location row, so an expense that becomes a transfer loses its place. An earlier transfer keeps what it has. (`Sources/VeyrandiApplication/Entry/NativeEntryPreparation.swift`)
- A recent manual operation is an input source. It is not an automatic payment or a recurrence. (`Sources/VeyrandiApplication/Entry/NativeEntryRecent.swift`)
- A repeat gets new identities and today's date. All original input context stays available for explicit review. (`Sources/VeyrandiApplication/Entry/NativeEntryRecent.swift`)
- An explicit account choice carries its currency. Incompatible monetary input is cleared and never converted. (`Sources/VeyrandiApplication/Entry/NativeEntrySourceSelection.swift`)
- The typed amount stays in its chosen currency. Only the rate depends on the account. (`Sources/VeyrandiApplication/Entry/NativeEntrySourceSelection.swift`)
- The chosen currency labels the typed digits. It is never a conversion of them. (`Sources/VeyrandiApplication/Entry/NativeEntrySourceSelection.swift`)
- A transfer moves the account currency, so a foreign amount is cleared and never read in another currency. (`Sources/VeyrandiApplication/Entry/NativeEntrySourceSelection.swift`)

### VeyrandiApplication: Exchange rates

- A typed rate wins. For income and expense, an empty rate uses the newest saved rate known on the record date. The record retains the rate that this returns. (`Sources/VeyrandiApplication/Entry/NativeEntryRate.swift`)
- An inverse or a cross rate has no exact decimal. The record retains a rate quantized to derivedScale as its accepted rate. (`Sources/VeyrandiApplication/Entry/NativeEntryRate.swift`)
- A transfer with an empty rate takes the rate from its two amounts. The scale starts at 12 and grows to at most 30 until the rate gives the received amount again; with no such scale, the entry is refused. A refund in a second currency uses the same derivation. (`Sources/VeyrandiApplication/Exchange/NativeDerivedRate.swift`)
- A correction of a transfer amount drops the accepted rate that the form loaded. A rate that the person typed stays. (`Sources/VeyrandiApplication/Entry/NativeEntryRate.swift`)
- Core refuses a rate dated after the record. A date edit turns the same value into a manual rate. (`Sources/VeyrandiApplication/Entry/NativeEntryRate.swift`)
- savedRate never assumes a rate of one. It returns nil when no rate is known. (`Sources/VeyrandiApplication/Entry/NativeEntryRate.swift`)

### VeyrandiApplication: Ledger commands

- startingFreshReview is for use only after the original review is abandoned through the authoritative receipt boundary. (`Sources/VeyrandiApplication/Entry/NativeEntryFreshReview.swift`)
- Core rules run before the review is persisted. The repository repeats them at acceptance. (`Sources/VeyrandiApplication/Entry/NativeEntryPreparation.swift`)

### VeyrandiApplication: Money

- Locale-aware parsing gives the parsed values. Core validates original currencies and conversion evidence. (`Sources/VeyrandiApplication/Entry/NativeEntryPreparation.swift`)

### VeyrandiApplication: Money rounding

- The account moves the exact amount that the accepted rate gives, with the same rounding as the preview. (`Sources/VeyrandiApplication/Entry/NativeEntryPreparation.swift`)

### VeyrandiApplication: Number input

- A right-to-left locale writes direction marks around the sign. They carry no value, so the parser removes them. (`Sources/VeyrandiApplication/Entry/NativeLocalizedDecimalInput.swift`)
- Digit groups follow the locale: three digits in most locales, and three then two in the Indian system. (`Sources/VeyrandiApplication/Entry/NativeLocalizedDecimalInput.swift`)
- The parser accepts ASCII digits and the digits that the locale writes. Digits of a script that the locale does not use are refused. (`Sources/VeyrandiApplication/Entry/NativeLocalizedDecimalInput.swift`)
- Each Unicode decimal digit set is contiguous from its zero, so the locale zero maps its digits. (`Sources/VeyrandiApplication/Entry/NativeLocalizedDecimalInput.swift`)

### VeyrandiApplication: Templates

- Core requires a template account in the template currency, so a foreign amount names no account. (`Sources/VeyrandiApplication/Entry/NativeTemplateSeed.swift`)
- Selecting a template returns raw input only. The regular review and an explicit Save own the financial effects. (`Sources/VeyrandiApplication/Entry/NativeTemplateUse.swift`)
- A template without an account can be foreign to the next account, so its amount keeps its own currency. (`Sources/VeyrandiApplication/Entry/NativeTemplateUse.swift`)

### VeyrandiPersistence: Drafts

- Half a coordinate, or a result field without its result, is a damaged draft, not a missing location. (`Sources/VeyrandiPersistence/Entry/EntryWireDraft.swift`)

### VeyrandiUI: Amount arithmetic

- Save evaluates a sum that is still in the field. A sum must therefore not disable Save when the amount does not parse yet. (`Sources/VeyrandiUI/Entry/NativeEntryForm.swift`)

### VeyrandiUI: Attachments

- A file added to a record that was never saved has no owner. Discard removes such files through the attachment store. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- The record of a discarded new draft never reaches the book. removeAttachments deletes its files, which would otherwise have no owner. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Command acceptance

- The session stores the identity and the reviewed command before it crosses the financial acceptance boundary. A retry then sends the same command. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- If cleanup of a retained draft fails, the durable command receipt still makes the retained draft idempotent. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- A changed payload is enabled only after a fresh receipt lookup proves that the original command was not accepted. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- keepMine replaces a stale command only after a fresh receipt lookup proves that the stale command was not accepted. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Command identity

- A changed or refused attempt cannot reuse the identity of the last attempt. lastAttempt keeps it so that the review can be removed. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)
- A kept review of an earlier attempt can hold the operation identity. A new command under the same identity always conflicts, so removeKeptReview removes that review and the setup replaces the identity. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)
- After a refused save the setup drops the pending basis. The next attempt reads current data, because the old basis would conflict again. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)

### VeyrandiUI: Currency conversion

- Preview and acceptance of an entry use the same conversion of the Currency level, the Rate level and the account amount. (`Sources/VeyrandiUI/Entry/NativeEntryConversionRows.swift`)

### VeyrandiUI: Duplicate hint

- The duplicate hint is advice only. It never blocks Save. (`Sources/VeyrandiUI/Entry/NativeEntryFormNotes.swift`)

### VeyrandiUI: Entry categories

- A transfer can classify its fee, and the fee is an expense. The picker therefore offers expense categories for a transfer. (`Sources/VeyrandiUI/Entry/NativeEntryCategoryPicker.swift`)

### VeyrandiUI: Entry conflicts

- When another change to a record is saved first, the person chooses which version stays. Nothing merges silently. (`Sources/VeyrandiUI/Entry/NativeEntryConflictSection.swift`)

### VeyrandiUI: Entry dates

- Last used applies only to a new form from Add. A calendar day or a seed keeps its own date. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Entry drafts

- Pause keeps the exact current input. Only an explicit discard removes a draft that was not accepted. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- deleteRetained uses the same path as Discard, so a reviewed command is abandoned first. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
- deleteRetained opens the draft only to delete it. If the delete fails, the draft must not stay as the form in progress. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Entry kinds

- An edit does not turn a record into a refund or into a plan. isNew limits the offered kinds. (`Sources/VeyrandiUI/Entry/NativeEntryKindPicker.swift`)

### VeyrandiUI: Entry rates

- A rate depends on the currency pair. A change to an account in the same currency keeps the typed rate. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Entry settings

- Each change sets its own fields on the newest stored preferences. The settings page holds more than one session over the same row, so one session must not make the next save of another fail. (`Sources/VeyrandiUI/EntryState/NativeEntrySettingsSession.swift`)

### VeyrandiUI: First-run setup

- Setup has no default currency. It never creates an account optimistically. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)
- A reinstall restores its backup without a throwaway first account. The currency row follows the common currencies so that they stay on the first screen at the largest text size. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)

### VeyrandiUI: Hidden amounts

- In hidden mode the rate field shows a rate only while the person types it. (`Sources/VeyrandiUI/Entry/NativeEntryConversionRows.swift`)

### VeyrandiUI: Keypad

- The decimal pad has no sign keys. Arithmetic and the calculator keypad therefore use the full keyboard. (`Sources/VeyrandiUI/Entry/NativeEntryFormNotes.swift`)
- A regular width also uses the full keyboard. The decimal pad of iPad is a popover, and the first tap on Save only closes it. (`Sources/VeyrandiUI/Entry/NativeEntryFormNotes.swift`)
- A choice page closes the keypad before it opens. If the system returns the keypad with the page, the save bar stays under it. (`Sources/VeyrandiUI/Entry/NativeEntryForm.swift`)

### VeyrandiUI: Overview links

- An accepted contextual draft stays recoverable until its separate noncash link is durable. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Planned payments

- A foreign amount stays out of the planned payment seed. The plan has the currency of its account. (`Sources/VeyrandiUI/Entry/NativeEntryForm.swift`)
- A plan payment is an actual payment in the currency of its stage. The form offers no later day and no other currency. (`Sources/VeyrandiUI/Entry/NativeEntryForm.swift`)
- The picker has no selection for the planned payment. The draft keeps its kind until a plan is saved. (`Sources/VeyrandiUI/Entry/NativeEntryKindPicker.swift`)
- The accepted record still needs its plan link. The draft stays so that the saved view can finish the link. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Rate input

- The rate field accepts only the decimal separator of the input locale. inputText replaces the canonical dot with that separator. (`Sources/VeyrandiUI/Entry/NativeEntryConversionRows.swift`)

### VeyrandiUI: Reviewed command lifecycle

- A setup that closes with a refused attempt leaves no kept review of that attempt. (`Sources/VeyrandiUI/AccountSetup/NativeSetupView.swift`)

### VeyrandiUI: SwiftUI bindings

- A native Binding must publish each edit synchronously before its next getter is evaluated. updateInput is therefore not async. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)

### VeyrandiUI: Transfers

- Only a transfer has a received amount. The incoming movement of an income is its own amount. (`Sources/VeyrandiPresentation/EntryState/NativeEntrySession.swift`)
